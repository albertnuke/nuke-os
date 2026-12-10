// Nuke Weather: which server the requests go to. MIT.
#pragma once
#include <QHostAddress>
#include <QUrl>

// The value of NUKE_WEATHER_API_BASE if it names a server on this computer, or
// nothing: no environment variable sends places to another host, or in the clear.
inline QString loopbackBase(const QString &value)
{
    const QUrl url(value, QUrl::StrictMode);
    if (!url.isValid() || (url.scheme() != QLatin1String("http") && url.scheme() != QLatin1String("https")))
        return {};
    const bool here = url.host() == QLatin1String("localhost") || QHostAddress(url.host()).isLoopback();
    const bool plain = url.userInfo().isEmpty() && !url.hasQuery() && !url.hasFragment() && (url.path().isEmpty() || url.path() == QLatin1String("/"));
    return here && plain ? url.toString(QUrl::StripTrailingSlash | QUrl::RemovePath) : QString();
}
