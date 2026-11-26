#include "notifier.h"

#include <QCoreApplication>
#include <QMetaObject>
#include <QProcess>
#include <QQmlEngine>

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

void Notifier::send(const QString &title, const QString &body, const QString &sessionId, const QString &windowId)
{
    // --wait keeps notify-send running until the notification is clicked or
    // dismissed, and it prints the chosen action. Arguments go straight to
    // the process (no shell), after `--` so a title can't read as a flag.
    auto *proc = new QProcess(this);
    proc->setProgram(QStringLiteral("notify-send"));
    proc->setArguments({QStringLiteral("--app-name=Little Arms"), QStringLiteral("--icon=little-arms"),
                        QStringLiteral("--action=default=Open"), QStringLiteral("--wait"), QStringLiteral("--"),
                        title.isEmpty() ? QStringLiteral("Little Arms") : title, body});
    connect(proc, &QProcess::finished, this, [this, proc, sessionId, windowId](int, QProcess::ExitStatus) {
        if (proc->readAllStandardOutput().trimmed() == "default")
            emit activated(sessionId, windowId);
        proc->deleteLater();
    });
    connect(proc, &QProcess::errorOccurred, proc, [proc](QProcess::ProcessError e) {
        if (e == QProcess::FailedToStart)
            proc->deleteLater();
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
