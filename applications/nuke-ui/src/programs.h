// Nuke.Ui: starting the system's other programs. MIT.
#pragma once
#include <QObject>
#include <QtQml/qqmlregistration.h>

// Programs.has("nuke-wifi") says whether a program is installed (in PATH), so
// that a view leaves out what is not there. Programs.start() runs it apart
// from the app, which may then close; failed() is sent if it did not start.
class Programs : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
public:
    using QObject::QObject;
    Q_INVOKABLE bool has(const QString &program) const;
    Q_INVOKABLE bool start(const QString &program, const QStringList &arguments = {});
Q_SIGNALS:
    void failed(const QString &program);
};
