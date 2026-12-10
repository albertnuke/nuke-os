// Nuke Settings: facts about this computer and its users. MIT.
#pragma once
#include <QObject>
#include <QVariantList>
#include <QtQml/qqmlregistration.h>

class SystemInfo : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QString hostName READ hostName CONSTANT FINAL)
    Q_PROPERTY(QString kernel READ kernel CONSTANT FINAL)
    Q_PROPERTY(QString architecture READ architecture CONSTANT FINAL)
    Q_PROPERTY(QString processor READ processor CONSTANT FINAL)
    Q_PROPERTY(QString memory READ memory CONSTANT FINAL)
    Q_PROPERTY(QString disk READ disk CONSTANT FINAL)
    Q_PROPERTY(QString qtVersion READ qtVersion CONSTANT FINAL)
    Q_PROPERTY(QString userName READ userName CONSTANT FINAL)
    Q_PROPERTY(QVariantList users READ users CONSTANT FINAL)            // {name, fullName, home, admin, me}
    Q_PROPERTY(QVariantList connections READ connections NOTIFY refreshed FINAL)  // {name, address, wireless}
    Q_PROPERTY(QVariantList batteries READ batteries NOTIFY refreshed FINAL)      // {name, percent, status}
public:
    using QObject::QObject;
    QString hostName() const;
    QString kernel() const;
    QString architecture() const;
    QString processor() const;
    QString memory() const;
    QString disk() const;
    QString qtVersion() const;
    QString userName() const;
    QVariantList users() const;
    QVariantList connections() const;
    QVariantList batteries() const;
    Q_INVOKABLE void refresh() { Q_EMIT refreshed(); }
Q_SIGNALS:
    void refreshed();
};
