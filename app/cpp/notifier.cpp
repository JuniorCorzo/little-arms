#include "notifier.h"

#include <QCoreApplication>
#include <QMetaObject>
#include <QProcess>
#include <QQmlEngine>
#include <QStandardPaths>

#include <atomic>

namespace {
// Read from the network thread, so atomic. The notifier lives as long as
// the app.
std::atomic<Notifier *> g_notifier{nullptr};
}

Notifier::Notifier(QObject *parent) : QObject(parent)
{
    // However QML makes the singleton, terminals reach this one.
    Notifier *none = nullptr;
    g_notifier.compare_exchange_strong(none, this);
}

Notifier *Notifier::instance()
{
    if (!g_notifier.load())
        new Notifier(QCoreApplication::instance());
    return g_notifier.load();
}

Notifier *Notifier::create(QQmlEngine *, QJSEngine *)
{
    Notifier *n = instance();
    QQmlEngine::setObjectOwnership(n, QQmlEngine::CppOwnership);
    return n;
}

bool Notifier::available() const
{
    static const bool found = !QStandardPaths::findExecutable(QStringLiteral("notify-send")).isEmpty();
    return found;
}

void Notifier::send(const QString &title, const QString &body, const QString &sessionId, const QString &windowId)
{
    constexpr int kMaxWaiting = 6;
    const QString key = sessionId + QLatin1Char('/') + windowId;

    // Replace this tab's notification instead of stacking another, and stop
    // waiting on the old one.
    QString replaceId;
    if (auto it = m_pending.find(key); it != m_pending.end()) {
        replaceId = it->id;
        if (auto *old = qobject_cast<QProcess *>(it->proc)) {
            old->disconnect(this);
            old->kill();
            old->deleteLater();
        }
        m_pending.erase(it);
        m_order.removeAll(key);
    }
    while (m_order.size() >= kMaxWaiting) {
        const QString oldest = m_order.takeFirst();
        if (auto *old = qobject_cast<QProcess *>(m_pending.take(oldest).proc)) {
            old->disconnect(this);
            old->kill();
            old->deleteLater();
        }
    }

    // --wait keeps notify-send running until the notification is clicked or
    // dismissed; --print-id puts its id first, then the chosen action.
    // Arguments go straight to the process (no shell), after `--` so a title
    // can't read as a flag.
    auto *proc = new QProcess(this);
    QStringList args{QStringLiteral("--app-name=Little Arms"), QStringLiteral("--icon=little-arms"),
                     QStringLiteral("--action=default=Open"), QStringLiteral("--print-id"), QStringLiteral("--wait")};
    if (!replaceId.isEmpty())
        args << QStringLiteral("--replace-id=") + replaceId;
    args << QStringLiteral("--") << (title.isEmpty() ? QStringLiteral("Little Arms") : title) << body;
    proc->setProgram(QStringLiteral("notify-send"));
    proc->setArguments(args);
    m_pending.insert(key, {proc, QString()});
    m_order.append(key);

    connect(proc, &QProcess::readyReadStandardOutput, this, [this, proc, key] {
        // The id arrives first, while the notification is still up.
        auto it = m_pending.find(key);
        if (it == m_pending.end() || it->proc != proc || !it->id.isEmpty() || !proc->canReadLine())
            return;
        it->id = QString::fromUtf8(proc->readLine()).trimmed();
    });
    auto finish = [this, proc, key] {
        if (auto it = m_pending.find(key); it != m_pending.end() && it->proc == proc) {
            m_pending.erase(it);
            m_order.removeAll(key);
        }
        proc->deleteLater();
    };
    connect(proc, &QProcess::finished, this, [this, proc, sessionId, windowId, finish](int, QProcess::ExitStatus) {
        const QList<QByteArray> lines = proc->readAllStandardOutput().split('\n');
        if (lines.contains("default"))
            emit activated(sessionId, windowId);
        finish();
    });
    connect(proc, &QProcess::errorOccurred, this, [finish](QProcess::ProcessError e) {
        if (e == QProcess::FailedToStart)
            finish();
    });
    proc->start();
}

void Notifier::terminalNotification(const QString &blockId, const QString &title, const QString &body)
{
    // Created by QML on the GUI thread at startup; never create it here.
    Notifier *n = g_notifier.load();
    if (!n)
        return;
    QMetaObject::invokeMethod(n, [n, blockId, title, body] { emit n->terminalNotified(blockId, title, body); },
                              Qt::QueuedConnection);
}
