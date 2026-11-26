#pragma once

// libghostty-vt has a struct field named `emit`, which is a Qt macro.
#pragma push_macro("emit")
#undef emit
#include <ghostty/vt.h>
#pragma pop_macro("emit")

#include <QByteArray>
#include <QHash>
#include <QObject>
#include <QString>

#include <atomic>
#include <memory>
#include <mutex>
#include <set>

#include "rust/cxx.h"

// The local replica of one Rex terminal block. The Rex data stream is a
// Ghostty snapshot followed by VT bytes, with Rex's own messages
// (`ESC _ rex1;<nonce>;<json> ESC \`) placed where they're safe to apply.
// Bytes arrive on the network thread; the renderer reads under `mutex`.
class TerminalCore
{
public:
    static std::shared_ptr<TerminalCore> get(const QString &blockId);
    static void drop(const QString &blockId);

    ~TerminalCore();

    // Network thread.
    void begin(uint64_t nonce);
    void feed(const uint8_t *data, size_t len);
    void ended();

    // GUI thread. Items register to hear about new output.
    void attach(QObject *item);
    void detach(QObject *item);
    void notified() { m_notifyPending = false; }

    std::mutex mutex;
    // Null until the first snapshot decodes. After a reconnect the old screen
    // stays here until the new stream's snapshot replaces it.
    GhosttyTerminal terminal = nullptr;
    bool childExited = false;

private:
    void tryDecodeSnapshot();
    void writeVt(const char *data, size_t len);
    void handleRexMessage(const QByteArray &json);
    void notify();
    void installCallbacks();
    static void onDesktopNotification(GhosttyTerminal, void *userdata, const GhosttyTerminalDesktopNotification *n);

    QString m_blockId;

    uint64_t m_nonce = 0;
    QByteArray m_nonceText;
    QByteArray m_snapshot; // bytes collected until the snapshot decodes
    bool m_awaitingSnapshot = true;
    QByteArray m_carry;    // a partial `ESC _ rex1;` message split across chunks

    std::mutex m_itemsMutex;
    std::set<QObject *> m_items;
    std::atomic<bool> m_notifyPending{false};
};

// Called from Rust (the data stream tasks).
void la_terminal_begin(rust::Str blockId, uint64_t nonce);
void la_terminal_feed(rust::Str blockId, rust::Slice<const uint8_t> bytes);
void la_terminal_ended(rust::Str blockId);
