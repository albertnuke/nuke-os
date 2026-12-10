// Nuke.Ui: opening links. MIT.
#include "links.h"
#include <QDesktopServices>
#include <QUrl>

static QUrl checked(const QString &link)
{
    const QUrl url(link, QUrl::StrictMode);
    if (!url.isValid())
        return {};
    if (url.scheme() == QLatin1String("https"))   // QUrl gives the scheme in small letters
        return url.host().isEmpty() || !url.userInfo().isEmpty() ? QUrl() : url;
    if (url.scheme() == QLatin1String("mailto"))
        return url.authority().isEmpty() && !url.path().isEmpty() ? url : QUrl();
    return {};
}

bool Links::allowed(const QString &link)
{
    return !checked(link).isEmpty();
}

bool Links::open(const QString &link)
{
    const QUrl url = checked(link);
    if (url.isEmpty()) {
        qWarning("Nuke.Ui: a link that is neither https: nor mailto: was not opened");
        return false;
    }
    return QDesktopServices::openUrl(url);
}
