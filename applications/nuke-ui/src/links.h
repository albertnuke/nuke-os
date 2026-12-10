// Nuke.Ui: opening links. MIT.
#pragma once
#include <QObject>
#include <QtQml/qqmlregistration.h>

// Links.open(link) is the only way from a view to the browser or the mail
// program. A link can come from a note, a file or a server, so only https: and
// mailto: are opened; file:, javascript:, http: and all others are not.
class Links : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
public:
    using QObject::QObject;
    Q_INVOKABLE static bool allowed(const QString &link);
    Q_INVOKABLE static bool open(const QString &link);   // false if it was not opened
};
