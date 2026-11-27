#pragma once

#include <QElapsedTimer>
#include <QMetaObject>

#include <cstdint>
#include <optional>

class QTimer;
struct xkb_context;
struct xkb_keymap;
struct xkb_state;
struct wl_display;
struct wl_event_queue;
struct wl_keyboard;
struct wl_registry;
struct wl_seat;

// The keyboard's XKB keymap, which says what each key types at each level
// of each layout. Qt keeps its own copy private, so on Wayland this binds
// the seat a second time, on an event queue of its own, takes a wl_keyboard
// whenever the seat has one, and follows its layout through the modifiers
// events. Nothing waits on the compositor: until the keymap arrives, and
// while the seat has no keyboard, there's none.
//
// On XCB and offscreen there's no keymap, and callers fall back to guessing
// from what the keys type.
class XkbKeymap
{
public:
    // The app's keymap. Asks the compositor for it on first use, so call it
    // only once QGuiApplication is up, and early, so it's there by the
    // first key.
    static XkbKeymap &instance();

    // Whether there's a keymap to ask, after reading what the compositor
    // has sent so far.
    bool available();

    // The character the key types with no modifiers in the active layout,
    // the keysym Ghostty reads for Kitty's primary key code. 0 when it types
    // none (Escape, a dead key) or there's no keymap.
    char32_t levelZero(uint32_t evdev);
    // The key's keysym with no modifiers in the active layout: Control_R
    // for right Alt under ctrl:ralt_rctrl. 0 with no keymap.
    uint32_t keysym(uint32_t evdev);

    // Whether Caps Lock and Num Lock are on, as the keymap's state has them.
    // None with no keymap, or one without the Lock and Mod2 modifiers.
    struct Locks { bool caps = false; bool num = false; };
    std::optional<Locks> locks();

    enum class Trust { NoKeymap, Trusted, Untrusted };
    // Whether an event's scancode is the physical key that made it. A
    // virtual keyboard (wtype, remote input) names its keys K1, K2 and so
    // on from keycode 9, so a name that isn't the evdev one gives it away,
    // as does text on a key that types none, or text another key types.
    // `typed` is the event's printable character, or 0.
    Trust scancodeTrust(uint32_t evdev, char32_t typed);

    // What the Wayland listener calls, and tests call with their own keymap.
    // setKeymap takes its own reference; null drops the keymap.
    void setKeymap(xkb_keymap *keymap);
    void updateMask(uint32_t depressed, uint32_t latched, uint32_t locked, uint32_t group);
    xkb_context *context() const { return m_context; }

private:
    XkbKeymap();
    void connectWayland();
    void disconnectWayland();
    void readPending();
    void bindSeat(uint32_t name, uint32_t version);
    void dropSeat();
    void followKeyboard(bool present);
    void releaseKeyboard();
    void waitForReplies();
    bool awaitingReplies() const;
    bool keyTypes(uint32_t keycode, char32_t c) const;
    bool otherKeyTypes(uint32_t keycode, char32_t c) const;
    bool evdevName(uint32_t keycode);

    xkb_context *m_context = nullptr;
    xkb_keymap *m_keymap = nullptr;
    xkb_state *m_state = nullptr;
    // A plain US keymap from the system's rules, for the evdev key names.
    xkb_keymap *m_reference = nullptr;
    bool m_referenceTried = false;

    wl_display *m_display = nullptr;
    wl_event_queue *m_queue = nullptr;
    wl_registry *m_registry = nullptr;
    wl_seat *m_seat = nullptr;
    uint32_t m_seatName = 0;
    bool m_capabilitiesKnown = false;
    wl_keyboard *m_keyboard = nullptr;
    bool m_keymapKnown = false;

    // Reads our queue while a reply is due, in case nothing else wakes the
    // event loop, and gives up after a while.
    QTimer *m_poll = nullptr;
    QElapsedTimer m_waited;
    QMetaObject::Connection m_beforeBlock;

    friend struct XkbKeymapListener;
};
