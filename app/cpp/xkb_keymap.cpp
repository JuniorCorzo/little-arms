#include "xkb_keymap.h"

#include <QAbstractEventDispatcher>
#include <QChar>
#include <QGuiApplication>
#include <QTimer>
#include <QtGui/qguiapplication_platform.h>

#include <xkbcommon/xkbcommon.h>
#if QT_CONFIG(wayland)
#include <wayland-client.h>
#endif

#include <algorithm>
#include <cstring>
#include <sys/mman.h>
#include <unistd.h>

namespace {

bool printable(char32_t c)
{
    return c >= 0x20 && c != 0x7f;
}

// Calls fn with each printable character the key types, at every level of
// every layout, until it returns true.
template <typename Fn>
bool anyChar(xkb_keymap *keymap, xkb_keycode_t keycode, Fn fn)
{
    const xkb_layout_index_t layouts = xkb_keymap_num_layouts_for_key(keymap, keycode);
    for (xkb_layout_index_t layout = 0; layout < layouts; ++layout) {
        const xkb_level_index_t levels = xkb_keymap_num_levels_for_key(keymap, keycode, layout);
        for (xkb_level_index_t level = 0; level < levels; ++level) {
            const xkb_keysym_t *syms = nullptr;
            const int n = xkb_keymap_key_get_syms_by_level(keymap, keycode, layout, level, &syms);
            for (int i = 0; i < n; ++i) {
                const char32_t c = xkb_keysym_to_utf32(syms[i]);
                if (printable(c) && fn(c))
                    return true;
            }
        }
    }
    return false;
}

bool sameLetter(char32_t a, char32_t b)
{
    return QChar::toLower(a) == QChar::toLower(b);
}

} // namespace

#if QT_CONFIG(wayland)
// The listeners for our registry, seat and keyboard. Of the keyboard, only
// the keymap and the modifiers (which carry the layout) matter; the keys
// themselves come through Qt.
struct XkbKeymapListener
{
    static void global(void *data, wl_registry *, uint32_t name, const char *interface, uint32_t version)
    {
        if (std::strcmp(interface, wl_seat_interface.name) == 0)
            static_cast<XkbKeymap *>(data)->bindSeat(name, version);
    }
    static void globalRemove(void *data, wl_registry *, uint32_t name)
    {
        auto *self = static_cast<XkbKeymap *>(data);
        if (self->m_seat && name == self->m_seatName)
            self->dropSeat();
    }
    static constexpr wl_registry_listener registryListener = {global, globalRemove};

    static void capabilities(void *data, wl_seat *, uint32_t capabilities)
    {
        auto *self = static_cast<XkbKeymap *>(data);
        self->m_capabilitiesKnown = true;
        self->followKeyboard(capabilities & WL_SEAT_CAPABILITY_KEYBOARD);
    }
    static void name(void *, wl_seat *, const char *) {}
    static constexpr wl_seat_listener seatListener = {capabilities, name};

    static void keymap(void *data, wl_keyboard *, uint32_t format, int32_t fd, uint32_t size)
    {
        auto *self = static_cast<XkbKeymap *>(data);
        self->m_keymapKnown = true;
        if (format != WL_KEYBOARD_KEYMAP_FORMAT_XKB_V1) {
            close(fd);
            self->setKeymap(nullptr);
            return;
        }
        // From version 7 the compositor may hand out a read-only shared
        // mapping, which must be mapped private.
        void *map = mmap(nullptr, size, PROT_READ, MAP_PRIVATE, fd, 0);
        close(fd);
        if (map == MAP_FAILED) {
            self->setKeymap(nullptr);
            return;
        }
        const char *text = static_cast<const char *>(map);
        xkb_keymap *keymap = xkb_keymap_new_from_buffer(self->m_context, text, strnlen(text, size),
                                                        XKB_KEYMAP_FORMAT_TEXT_V1, XKB_KEYMAP_COMPILE_NO_FLAGS);
        munmap(map, size);
        // A keymap that doesn't compile leaves none, not the last one, so
        // the keys fall back to what they type instead of a stale layout.
        self->setKeymap(keymap);
        if (keymap)
            xkb_keymap_unref(keymap);
    }
    static void enter(void *, wl_keyboard *, uint32_t, wl_surface *, wl_array *) {}
    static void leave(void *, wl_keyboard *, uint32_t, wl_surface *) {}
    static void key(void *, wl_keyboard *, uint32_t, uint32_t, uint32_t, uint32_t) {}
    static void modifiers(void *data, wl_keyboard *, uint32_t, uint32_t depressed, uint32_t latched,
                          uint32_t locked, uint32_t group)
    {
        static_cast<XkbKeymap *>(data)->updateMask(depressed, latched, locked, group);
    }
    static void repeatInfo(void *, wl_keyboard *, int32_t, int32_t) {}
    static constexpr wl_keyboard_listener keyboardListener = {keymap, enter, leave, key, modifiers, repeatInfo};
};
#endif

XkbKeymap &XkbKeymap::instance()
{
    // Never deleted: the Wayland side lets go at aboutToQuit, while the
    // display is still up, and the rest goes with the process.
    static XkbKeymap *keymap = new XkbKeymap;
    return *keymap;
}

XkbKeymap::XkbKeymap()
{
    m_context = xkb_context_new(XKB_CONTEXT_NO_FLAGS);
    if (m_context && QGuiApplication::platformName().startsWith(u"wayland"))
        connectWayland();
}

// A registry, seat and keyboard of our own, on a queue of our own so Qt
// never dispatches their events. Qt's event thread reads the socket, which
// sorts our events onto our queue, and wakes the GUI thread to dispatch its
// own. We dispatch ours, without blocking, each time the event loop is about
// to sleep and when a key arrives, so a key that comes after the keymap
// finds it. Nothing here waits for the compositor.
//
// Qt's seat is the first one announced, and so is ours. Its own wl_seat
// proxy can't be listened to a second time, and the capabilities are what
// say when a keyboard comes and goes.
void XkbKeymap::connectWayland()
{
#if QT_CONFIG(wayland)
    auto *wayland = qGuiApp->nativeInterface<QNativeInterface::QWaylandApplication>();
    if (!wayland || !wayland->display())
        return;
    m_display = wayland->display();
    m_queue = wl_display_create_queue(m_display);
    if (!m_queue)
        return;
    // A wrapper puts the registry on our queue without touching the
    // display's default queue, which is Qt's.
    auto *display = static_cast<wl_display *>(wl_proxy_create_wrapper(m_display));
    if (!display) {
        wl_event_queue_destroy(m_queue);
        m_queue = nullptr;
        return;
    }
    wl_proxy_set_queue(reinterpret_cast<wl_proxy *>(display), m_queue);
    m_registry = wl_display_get_registry(display);
    wl_proxy_wrapper_destroy(display);
    wl_registry_add_listener(m_registry, &XkbKeymapListener::registryListener, this);
    wl_display_flush(m_display);

    m_poll = new QTimer(qGuiApp);
    m_poll->setInterval(10);
    QObject::connect(m_poll, &QTimer::timeout, m_poll, [this] {
        readPending();
        if (!awaitingReplies() || m_waited.hasExpired(5000))
            m_poll->stop();
    });
    waitForReplies();
    if (auto *dispatcher = QAbstractEventDispatcher::instance(qGuiApp->thread()))
        m_beforeBlock = QObject::connect(dispatcher, &QAbstractEventDispatcher::aboutToBlock, m_poll, [this] { readPending(); });
    QObject::connect(qGuiApp, &QCoreApplication::aboutToQuit, qGuiApp, [this] { disconnectWayland(); });
#endif
}

void XkbKeymap::disconnectWayland()
{
#if QT_CONFIG(wayland)
    QObject::disconnect(m_beforeBlock);
    if (m_poll)
        m_poll->stop();
    if (m_seat)
        dropSeat();
    if (m_registry) {
        wl_registry_destroy(m_registry);
        m_registry = nullptr;
    }
    if (m_queue) {
        wl_event_queue_destroy(m_queue);
        m_queue = nullptr;
    }
    m_display = nullptr;
    setKeymap(nullptr);
#endif
}

#if QT_CONFIG(wayland)
void XkbKeymap::bindSeat(uint32_t name, uint32_t version)
{
    if (m_seat)
        return;
    // Version 5 for release; 7 for keymaps mapped read-only, which the
    // listener already maps private.
    m_seat = static_cast<wl_seat *>(wl_registry_bind(m_registry, name, &wl_seat_interface, std::min(version, 7u)));
    m_seatName = name;
    m_capabilitiesKnown = false;
    wl_seat_add_listener(m_seat, &XkbKeymapListener::seatListener, this);
    waitForReplies();
}

void XkbKeymap::dropSeat()
{
    releaseKeyboard();
    if (wl_seat_get_version(m_seat) >= WL_SEAT_RELEASE_SINCE_VERSION)
        wl_seat_release(m_seat);
    else
        wl_seat_destroy(m_seat);
    m_seat = nullptr;
    m_seatName = 0;
}

// The seat's keyboard comes and goes with its capability: a keyboard
// unplugged and plugged back in, or a different one, comes back as a new
// wl_keyboard with its own keymap. Asking a seat that has never had a
// keyboard for one is a protocol error, so this waits for it to say so.
void XkbKeymap::followKeyboard(bool present)
{
    if (present && !m_keyboard) {
        m_keyboard = wl_seat_get_keyboard(m_seat);
        m_keymapKnown = false;
        wl_keyboard_add_listener(m_keyboard, &XkbKeymapListener::keyboardListener, this);
        waitForReplies();
    } else if (!present && m_keyboard) {
        releaseKeyboard();
    }
}

void XkbKeymap::releaseKeyboard()
{
    if (m_keyboard) {
        if (wl_keyboard_get_version(m_keyboard) >= WL_KEYBOARD_RELEASE_SINCE_VERSION)
            wl_keyboard_release(m_keyboard);
        else
            wl_keyboard_destroy(m_keyboard);
        m_keyboard = nullptr;
    }
    // Until the next keyboard's keymap arrives, keys go by what they type.
    setKeymap(nullptr);
}
#endif

void XkbKeymap::waitForReplies()
{
    if (m_poll && !m_poll->isActive()) {
        m_waited.start();
        m_poll->start();
    }
}

// Whether the compositor still owes us a seat, its capabilities, or the
// keyboard's keymap.
bool XkbKeymap::awaitingReplies() const
{
    return m_queue && (!m_seat || !m_capabilitiesKnown || (m_keyboard && !m_keymapKnown));
}

void XkbKeymap::readPending()
{
#if QT_CONFIG(wayland)
    if (!m_queue)
        return;
    const int dispatched = wl_display_dispatch_queue_pending(m_display, m_queue);
    if (dispatched < 0) {
        // The connection is broken, and Qt is about to find out too.
        QObject::disconnect(m_beforeBlock);
        m_poll->stop();
        m_keyboard = nullptr;
        m_seat = nullptr;
        m_registry = nullptr;
        m_queue = nullptr;
        setKeymap(nullptr);
    } else if (dispatched > 0) {
        // The listeners may have asked for a seat or keyboard.
        wl_display_flush(m_display);
    }
#endif
}

void XkbKeymap::setKeymap(xkb_keymap *keymap)
{
    if (m_state)
        xkb_state_unref(m_state);
    if (m_keymap)
        xkb_keymap_unref(m_keymap);
    m_state = nullptr;
    m_keymap = keymap ? xkb_keymap_ref(keymap) : nullptr;
    if (m_keymap) {
        m_state = xkb_state_new(m_keymap);
        if (!m_state) {
            xkb_keymap_unref(m_keymap);
            m_keymap = nullptr;
        }
    }
}

void XkbKeymap::updateMask(uint32_t depressed, uint32_t latched, uint32_t locked, uint32_t group)
{
    if (m_state)
        xkb_state_update_mask(m_state, depressed, latched, locked, 0, 0, group);
}

bool XkbKeymap::available()
{
    readPending();
    return m_state;
}

uint32_t XkbKeymap::keysym(uint32_t evdev)
{
    readPending();
    if (!m_state || !evdev)
        return 0;
    const xkb_keycode_t keycode = evdev + 8;
    // The layout the key is in now: the active one, or where the key wraps
    // or clamps to when it has fewer.
    const xkb_layout_index_t layout = xkb_state_key_get_layout(m_state, keycode);
    if (layout == XKB_LAYOUT_INVALID)
        return 0;
    const xkb_keysym_t *syms = nullptr;
    if (xkb_keymap_key_get_syms_by_level(m_keymap, keycode, layout, 0, &syms) < 1)
        return 0;
    return syms[0];
}

char32_t XkbKeymap::levelZero(uint32_t evdev)
{
    const uint32_t sym = keysym(evdev);
    return sym ? xkb_keysym_to_utf32(sym) : 0;
}

std::optional<XkbKeymap::Locks> XkbKeymap::locks()
{
    readPending();
    if (!m_state)
        return std::nullopt;
    const int caps = xkb_state_mod_name_is_active(m_state, XKB_MOD_NAME_CAPS, XKB_STATE_MODS_EFFECTIVE);
    const int num = xkb_state_mod_name_is_active(m_state, XKB_MOD_NAME_NUM, XKB_STATE_MODS_EFFECTIVE);
    if (caps < 0 || num < 0)
        return std::nullopt;
    return Locks{caps > 0, num > 0};
}

bool XkbKeymap::keyTypes(uint32_t keycode, char32_t c) const
{
    return anyChar(m_keymap, keycode, [c](char32_t k) { return sameLetter(k, c); });
}

bool XkbKeymap::otherKeyTypes(uint32_t keycode, char32_t c) const
{
    const xkb_keycode_t last = xkb_keymap_max_keycode(m_keymap);
    for (xkb_keycode_t k = xkb_keymap_min_keycode(m_keymap); k <= last; ++k) {
        if (k != keycode && keyTypes(k, c))
            return true;
    }
    return false;
}

// Whether the keymap calls the key what the evdev keycodes do. Every real
// keymap on Wayland uses them, since the kernel's keycodes are what reach
// the compositor; wtype's names its keys K1, K2 and so on.
bool XkbKeymap::evdevName(uint32_t keycode)
{
    if (!m_referenceTried) {
        m_referenceTried = true;
        const xkb_rule_names names = {"evdev", "pc105", "us", "", ""};
        m_reference = xkb_keymap_new_from_names(m_context, &names, XKB_KEYMAP_COMPILE_NO_FLAGS);
    }
    if (!m_reference)
        return true;
    const char *expected = xkb_keymap_key_get_name(m_reference, keycode);
    if (!expected)
        return true;
    const char *name = xkb_keymap_key_get_name(m_keymap, keycode);
    return name && std::strcmp(name, expected) == 0;
}

XkbKeymap::Trust XkbKeymap::scancodeTrust(uint32_t evdev, char32_t typed)
{
    if (!available())
        return Trust::NoKeymap;
    if (!evdev)
        return Trust::Untrusted;
    const xkb_keycode_t keycode = evdev + 8;
    if (!evdevName(keycode))
        return Trust::Untrusted;
    if (!printable(typed) || keyTypes(keycode, typed))
        return Trust::Trusted;
    // Text the key has nowhere in its levels. A compose sequence or an
    // input method makes that on a key that types (é from ´ then e), so
    // it's only a tell on a key that types nothing, or when another key is
    // the one that types it.
    const bool typesAnything = anyChar(m_keymap, keycode, [](char32_t) { return true; });
    return typesAnything && !otherKeyTypes(keycode, typed) ? Trust::Trusted : Trust::Untrusted;
}
