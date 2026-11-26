#pragma once

#include <QObject>
#include <QString>
#include <QtQml/qqmlregistration.h>

class QQmlEngine;
class QJSEngine;

// Desktop notifications through notify-send, which every Omarchy desktop
// (mako, swaync, dunst) answers. Clicking a notification's default action
// emits `activated` with what was passed in, so the app can open that tab.
//
// Terminals hand OSC 9 / OSC 777 notifications here from the network
// thread; they reach QML as `terminalNotified` on the GUI thread.
class Notifier : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

public:
    explicit Notifier(QObject *parent = nullptr);
    static Notifier *instance();
    static Notifier *create(QQmlEngine *, QJSEngine *);

    Q_INVOKABLE void send(const QString &title, const QString &body, const QString &sessionId,
                          const QString &windowId);

    // Any thread.
    static void terminalNotification(const QString &blockId, const QString &title, const QString &body);

signals:
    void activated(const QString &sessionId, const QString &windowId);
    void terminalNotified(const QString &blockId, const QString &title, const QString &body);
};
