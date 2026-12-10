// Nuke.Ui: which of the two Ion variants to show. MIT.
#include "themesource.h"
#include <QFileInfo>
#include <QGuiApplication>
#include <QSettings>
#include <QStyleHints>

static QSettings *uiSettings()
{
    return new QSettings(QStringLiteral("nukeos"), QStringLiteral("ui"));
}

ThemeSource::ThemeSource(QObject *parent) : QObject(parent)
{
    connect(QGuiApplication::styleHints(), &QStyleHints::colorSchemeChanged, this, &ThemeSource::changed);
    // The directory, not the file: QSettings replaces the file when it saves.
    connect(&m_watcher, &QFileSystemWatcher::directoryChanged, this, &ThemeSource::readPreference);
    readPreference();
}

void ThemeSource::readPreference()
{
    QScopedPointer<QSettings> s(uiSettings());
    const QString dir = QFileInfo(s->fileName()).absolutePath();
    if (m_watcher.directories().isEmpty() && QFileInfo(dir).isDir())
        m_watcher.addPath(dir);
    const QString value = s->value(QStringLiteral("theme")).toString();
    const QString preference = value == QLatin1String("dark") || value == QLatin1String("light")
        ? value : QStringLiteral("auto");
    if (preference == m_preference)
        return;
    m_preference = preference;
    Q_EMIT changed();
}

void ThemeSource::setPreference(const QString &preference)
{
    if (preference == m_preference)
        return;
    {
        QScopedPointer<QSettings> s(uiSettings());
        s->setValue(QStringLiteral("theme"), preference);
    }
    readPreference();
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
