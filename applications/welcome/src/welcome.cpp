// Nuke Welcome: what the window knows about this system and this user. MIT.
#include "welcome.h"
#include "guide.h"
#include <QDesktopServices>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QSettings>
#include <QStandardPaths>
#include <QUrl>
#include <cstdio>

static QString settingsPath()
{
    return QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation)
        + QStringLiteral("/nukeos/welcome.conf");
}

// NUKE_WELCOME_DOCS and NUKE_WELCOME_LIVE are for development (README.md).
static QString documents()
{
    return qEnvironmentVariable("NUKE_WELCOME_DOCS", QStringLiteral("/usr/share/doc/nukeos"));
}

bool Welcome::isLive()
{
    return QFileInfo::exists(QStringLiteral("/run/nukeos/live")) || qEnvironmentVariableIntValue("NUKE_WELCOME_LIVE") == 1;
}

bool Welcome::wantedAtLogin()
{
    if (isLive())
        return false;
    const QSettings s(settingsPath(), QSettings::IniFormat);
    return !s.value(QStringLiteral("shown"), false).toBool() || s.value(QStringLiteral("showAtLogin"), false).toBool();
}

Welcome::Welcome(QObject *parent) : QObject(parent)
{
    const QSettings s(settingsPath(), QSettings::IniFormat);
    m_showAtLogin = s.value(QStringLiteral("showAtLogin"), false).toBool();
}

QVariantList Welcome::guide() const
{
    QFile f(documents() + QStringLiteral("/GETTING-STARTED.md"));
    return f.open(QIODevice::ReadOnly) ? readGuide(QString::fromUtf8(f.readAll())) : QVariantList();
}

void Welcome::remember()
{
    QDir().mkpath(QFileInfo(settingsPath()).absolutePath());
    QSettings s(settingsPath(), QSettings::IniFormat);
    s.setValue(QStringLiteral("shown"), true);
    s.setValue(QStringLiteral("showAtLogin"), m_showAtLogin);
    s.sync();
    if (s.status() != QSettings::NoError)
        std::fprintf(stderr, "nuke-welcome: could not save %s\n", qPrintable(settingsPath()));
}

void Welcome::openDocuments()
{
    QDesktopServices::openUrl(QUrl::fromLocalFile(documents()));
}
