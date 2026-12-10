// Nuke Clock: telling that the time is over. MIT.
#include "alert.h"
#include <QDBusConnection>
#include <QDBusMessage>
#include <QDBusPendingCall>
#include <QProcess>
#include <QStandardPaths>
#include <QVariantMap>

void Alert::show(const QString &title, const QString &text)
{
    QDBusMessage m = QDBusMessage::createMethodCall(QStringLiteral("org.freedesktop.Notifications"), QStringLiteral("/org/freedesktop/Notifications"),
                                                    QStringLiteral("org.freedesktop.Notifications"), QStringLiteral("Notify"));
    m << QStringLiteral("Clock") << 0u << QStringLiteral("nuke-clock") << title << text << QStringList()
      << QVariantMap{{QStringLiteral("desktop-entry"), QStringLiteral("nuke-clock")}} << 0;   // 0: until it is closed
    QDBusConnection::sessionBus().asyncCall(m);

    const QString player = QStandardPaths::findExecutable(QStringLiteral("pw-play"));
    if (!player.isEmpty())
        QProcess::startDetached(player, {QStringLiteral(NUKE_CLOCK_SOUND)});
}
