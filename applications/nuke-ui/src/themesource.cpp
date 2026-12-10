// Nuke.Ui: which of the two Ion variants to show. MIT.
#include "themesource.h"
#include <QGuiApplication>
#include <QStyleHints>

ThemeSource::ThemeSource(QObject *parent) : QObject(parent)
{
    connect(QGuiApplication::styleHints(), &QStyleHints::colorSchemeChanged, this, &ThemeSource::changed);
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
    for (const QString &choice : {m_mode, env}) {
        if (choice == QLatin1String("dark"))
            return true;
        if (choice == QLatin1String("light"))
            return false;
    }
    return QGuiApplication::styleHints()->colorScheme() != Qt::ColorScheme::Light;
}
