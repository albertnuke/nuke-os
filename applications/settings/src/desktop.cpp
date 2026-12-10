// Nuke Settings: what the desktop looks like outside the Nuke apps. MIT.
#include "desktop.h"
#include "inifile.h"
#include <QDir>
#include <QProcess>
#include <QSettings>
#include <QStandardPaths>

Desktop::Desktop(QObject *parent) : QObject(parent)
{
    // NUKE_SETTINGS_WALLPAPERS names another folder (development).
    const QDir dir(qEnvironmentVariable("NUKE_SETTINGS_WALLPAPERS", QStringLiteral("/usr/share/backgrounds/nukeos")));
    const QList<QPair<QString, QString>> known{{QStringLiteral("nukeos-wallpaper-midnight.png"), tr("Ion Night")},
                                               {QStringLiteral("nukeos-wallpaper.png"), tr("Ion")},
                                               {QStringLiteral("nukeos-wallpaper-centre.png"), tr("Ion Centre")}};
    for (const auto &[file, name] : known) {
        if (dir.exists(file))
            m_wallpapers.append(QVariantMap{{QStringLiteral("name"), name}, {QStringLiteral("path"), dir.filePath(file)},
                                            {QStringLiteral("url"), QUrl::fromLocalFile(dir.filePath(file))}});
    }
    const QString conf = QStandardPaths::locate(QStandardPaths::GenericConfigLocation, QStringLiteral("pcmanfm-qt/lxqt/settings.conf"));
    if (!conf.isEmpty())
        m_wallpaper = QSettings(conf, QSettings::IniFormat).value(QStringLiteral("Desktop/Wallpaper")).toString();
}

void Desktop::setWallpaper(const QString &path)
{
    auto *p = new QProcess(this);
    connect(p, &QProcess::errorOccurred, this, [this, p] { p->deleteLater(); Q_EMIT wallpaperFailed(); });
    connect(p, &QProcess::finished, this, [this, p, path](int code, QProcess::ExitStatus status) {
        p->deleteLater();
        if (code != 0 || status != QProcess::NormalExit) {
            Q_EMIT wallpaperFailed();
            return;
        }
        m_wallpaper = path;
        Q_EMIT wallpaperChanged();
    });
    p->start(QStringLiteral("pcmanfm-qt"), {QStringLiteral("--profile=lxqt"), QStringLiteral("--set-wallpaper"), path, QStringLiteral("--wallpaper-mode=zoom")});
}

bool Desktop::setDark(bool dark)
{
    const QString config = QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation);
    const QByteArray theme = dark ? "Adwaita-dark" : "Adwaita";
    bool ok = true;
    for (const char *version : {"gtk-3.0", "gtk-4.0"})
        ok &= setKeys(config + QLatin1Char('/') + QLatin1String(version) + QStringLiteral("/settings.ini"), "Settings",
                      {{"gtk-application-prefer-dark-theme", dark ? "true" : "false"}, {"gtk-theme-name", theme}});
    // Portals hand GSettings' value to Flatpak apps.
    const QString gsettings = QStandardPaths::findExecutable(QStringLiteral("gsettings"));
    if (!gsettings.isEmpty()) {
        const QString schema = QStringLiteral("org.gnome.desktop.interface");
        QProcess::startDetached(gsettings, {QStringLiteral("set"), schema, QStringLiteral("color-scheme"), dark ? QStringLiteral("prefer-dark") : QStringLiteral("prefer-light")});
        QProcess::startDetached(gsettings, {QStringLiteral("set"), schema, QStringLiteral("gtk-theme"), QString::fromLatin1(theme)});
    }
    return ok;
}
