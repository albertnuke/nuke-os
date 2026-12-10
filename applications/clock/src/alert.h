// Nuke Clock: telling that the time is over. MIT.
#pragma once
#include <QObject>
#include <QtQml/qqmlregistration.h>

class Alert : public QObject
{
    Q_OBJECT
    QML_ELEMENT
public:
    using QObject::QObject;
    // A desktop notification, and a chime through PipeWire.
    Q_INVOKABLE void show(const QString &title, const QString &text);
};
