// Nuke Settings: the time zone and automatic time, through timedatectl. MIT.
#pragma once
#include <QDateTime>
#include <QObject>
#include <QStringList>
#include <QTimer>
#include <QtQml/qqmlregistration.h>

// systemd asks for the password itself (polkit) when it needs one.
class Clock : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QString time READ time NOTIFY ticked FINAL)
    Q_PROPERTY(QString date READ date NOTIFY ticked FINAL)
    Q_PROPERTY(bool adjustable READ adjustable CONSTANT FINAL)
    Q_PROPERTY(bool busy READ busy NOTIFY changed FINAL)
    Q_PROPERTY(QString zone READ zone NOTIFY changed FINAL)
    Q_PROPERTY(bool automatic READ automatic NOTIFY changed FINAL)
    Q_PROPERTY(bool synchronized READ synchronized NOTIFY changed FINAL)
public:
    explicit Clock(QObject *parent = nullptr);
    QString time() const;
    QString date() const;
    bool adjustable() const { return !m_tool.isEmpty(); }
    bool busy() const { return m_busy; }
    QString zone() const { return m_zone; }
    bool automatic() const { return m_automatic; }
    bool synchronized() const { return m_synchronized; }
    Q_INVOKABLE QStringList zones(const QString &search) const;
    Q_INVOKABLE void setZone(const QString &zone);
    Q_INVOKABLE void setAutomatic(bool automatic);
Q_SIGNALS:
    void ticked();
    void changed();
    void failed(const QString &reason);
private:
    void read();
    void run(const QStringList &arguments);
    QTimer m_timer;
    QString m_tool, m_zone;
    QStringList m_zones;
    bool m_busy = false, m_automatic = false, m_synchronized = false;
};
