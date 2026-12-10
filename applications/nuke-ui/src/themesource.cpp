// Nuke.Ui: which of the two Ion variants to show. MIT.
#include "themesource.h"
#include <QFileInfo>
#include <QGuiApplication>
#include <QSettings>
#include <QStyleHints>

ThemeSource::ThemeSource(QObject *parent) : QObject(parent)
{
    connect(QGuiApplication::styleHints(), &QStyleHints::colorSchemeChanged, this, &ThemeSource::changed);
    // The directory, not the file: QSettings replaces the file when it saves.
    connect(&m_watcher, &QFileSystemWatcher::directoryChanged, this, &ThemeSource::read);
    read();
}

void ThemeSource::read()
{
    const QSettings s(QStringLiteral("nukeos"), QStringLiteral("ui"));
    const QString dir = QFileInfo(s.fileName()).absolutePath();
    if (m_watcher.directories().isEmpty() && QFileInfo(dir).isDir())
        m_watcher.addPath(dir);
    const QString theme = s.value(QStringLiteral("theme")).toString();
    const QString preference = theme == QLatin1String("dark") || theme == QLatin1String("light") ? theme : QStringLiteral("auto");
    const QString accent = s.value(QStringLiteral("accent"), QStringLiteral("ion")).toString();
    const bool reduced = s.value(QStringLiteral("reducedMotion"), false).toBool();
    if (preference == m_preference && accent == m_accent && reduced == m_reducedMotion)
        return;
    m_preference = preference;
    m_accent = accent;
    m_reducedMotion = reduced;
    Q_EMIT changed();
}

void ThemeSource::write(const QString &key, const QVariant &value)
{
    {
        QSettings s(QStringLiteral("nukeos"), QStringLiteral("ui"));
        s.setValue(key, value);
    }
    read();
}

void ThemeSource::setPreference(const QString &preference)
{
    if (preference != m_preference)
        write(QStringLiteral("theme"), preference);
}

void ThemeSource::setAccentName(const QString &name)
{
    if (name != m_accent)
        write(QStringLiteral("accent"), name);
}

bool ThemeSource::reducedMotion() const
{
    return m_reducedMotion || qEnvironmentVariableIntValue("NUKE_UI_REDUCED_MOTION") == 1;
}

void ThemeSource::setReducedMotion(bool reduced)
{
    if (reduced != m_reducedMotion)
        write(QStringLiteral("reducedMotion"), reduced);
}

void ThemeSource::setMode(const QString &mode)
{
    if (mode == m_mode)
        return;
    m_mode = mode;
    Q_EMIT changed();
}

bool ThemeSource::dark() const
{
    const QString env = qEnvironmentVariable("NUKE_UI_THEME");
    for (const QString &choice : {m_mode, env, m_preference}) {
        if (choice == QLatin1String("dark"))
            return true;
        if (choice == QLatin1String("light"))
            return false;
    }
    return QGuiApplication::styleHints()->colorScheme() != Qt::ColorScheme::Light;
}
