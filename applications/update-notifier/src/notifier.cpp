// Nuke Update Notifier: the panel icon and whether it comes at login. MIT.
#include "notifier.h"
#include <QCoreApplication>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QProcess>
#include <QSaveFile>
#include <QStandardPaths>

static const char autostart[] = R"([Desktop Entry]
Type=Application
Name=System Updates icon
TryExec=nuke-update-notifier
Exec=nuke-update-notifier --tray
OnlyShowIn=LXQt;
X-LXQt-Need-Tray=true
)";

Notifier *Notifier::self()
{
    static auto *notifier = new Notifier;   // lives as long as the program; the menu must not outlive QApplication
    return notifier;
}

Notifier *Notifier::create(QQmlEngine *, QJSEngine *)
{
    QJSEngine::setObjectOwnership(self(), QJSEngine::CppOwnership);
    return self();
}

Notifier::Notifier()
{
    m_menu.addAction(tr("System updates arrive in Nuke OS 0.4"))->setEnabled(false);
    m_menu.addSeparator();
    if (!QStandardPaths::findExecutable(QStringLiteral("nuke-software")).isEmpty())
        m_menu.addAction(QIcon::fromTheme(QStringLiteral("nuke-software")), tr("Open Nuke Software"), this,
                         [] { QProcess::startDetached(QStringLiteral("nuke-software"), {}); });
    m_menu.addAction(tr("About updates"), this, &Notifier::openRequested);
    m_menu.addAction(tr("Hide"), this, [this] { setIconShown(false); });
    m_icon.setIcon(QIcon::fromTheme(QStringLiteral("software-update-available-symbolic"), QIcon::fromTheme(QStringLiteral("nuke-update-notifier"))));
    m_icon.setToolTip(news());
    m_icon.setContextMenu(&m_menu);
    connect(&m_icon, &QSystemTrayIcon::activated, this, [this](QSystemTrayIcon::ActivationReason reason) {
        if (reason == QSystemTrayIcon::Trigger)
            Q_EMIT openRequested();
    });
}

QString Notifier::autostartPath()
{
    return QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation) + QStringLiteral("/autostart/nuke-update-notifier.desktop");
}

void Notifier::showIcon()
{
    m_icon.show();
    Q_EMIT iconShownChanged();
}

void Notifier::setIconShown(bool shown)
{
    const QString path = autostartPath();
    QString error;
    if (shown) {
        QSaveFile f(path);
        if (!QDir().mkpath(QFileInfo(path).absolutePath()) || !f.open(QIODevice::WriteOnly)
            || f.write(autostart) != qint64(sizeof autostart - 1) || !f.commit())
            error = f.errorString();
    } else {
        QFile f(path);
        if (f.exists() && !f.remove())
            error = f.errorString();
    }
    if (!error.isEmpty())
        Q_EMIT failed(error);
    m_icon.setVisible(shown);
    Q_EMIT iconShownChanged();
}
