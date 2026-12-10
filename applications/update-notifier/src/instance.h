// Nuke Update Notifier: one process per session, found on D-Bus. MIT.
#pragma once
#include <QDBusConnection>
#include <QDBusConnectionInterface>
#include <QDBusError>
#include <QDBusMessage>

// Takes the name. True if another process has it and, with `open`, has shown its
// window: this one may leave. Any other trouble with D-Bus is no reason to leave;
// the program then runs without the name.
inline bool handedOver(QDBusConnection bus, const QString &name, const QString &path, bool open)
{
    if (!bus.isConnected()) {
        qWarning("nuke-update-notifier: no session bus, going on without it");
        return false;
    }
    if (bus.registerService(name))
        return false;
    const QString why = bus.lastError().message();
    if (!bus.interface()->isServiceRegistered(name).value()) {
        qWarning("nuke-update-notifier: could not take the D-Bus name, going on without it: %s", qPrintable(why));
        return false;
    }
    if (!open)
        return true;
    const QDBusMessage reply = bus.call(QDBusMessage::createMethodCall(name, path, name, QStringLiteral("Open")), QDBus::Block, 3000);
    if (reply.type() == QDBusMessage::ReplyMessage)
        return true;
    qWarning("nuke-update-notifier: the running one does not answer, opening a window here: %s", qPrintable(reply.errorMessage()));
    return false;
}
