// Nuke Clock: the time in other places. MIT.
#pragma once
#include <QDateTime>
#include <QObject>
#include <QStringList>
#include <QTimer>
#include <QVariantMap>
#include <QtQml/qqmlregistration.h>

// Time zones come from the system's own database; nothing is looked up online.
// NUKE_CLOCK_NOW=2026-12-10T15:20:40Z stops the clock (pictures, tests).
class WorldClock : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QStringList places READ places NOTIFY placesChanged FINAL)   // "Europe/Paris"
    Q_PROPERTY(QString here READ here CONSTANT FINAL)
    Q_PROPERTY(int revision READ revision NOTIFY ticked FINAL)              // changes every second
public:
    explicit WorldClock(QObject *parent = nullptr);
    QStringList places() const { return m_places; }
    QString here() const { return m_here; }
    int revision() const { return m_revision; }

    // {city, region, time, suffix, date, day, difference, hour, minute, second, light}
    Q_INVOKABLE QVariantMap at(const QString &zone) const;
    Q_INVOKABLE QVariantList search(const QString &words) const;            // {zone, city, region}
    Q_INVOKABLE void add(const QString &zone);
    Q_INVOKABLE void remove(const QString &zone);
    Q_INVOKABLE void move(const QString &zone, int by);

    static QString city(const QString &zone);
    static QString difference(int seconds);                                 // "3 h 30 min ahead"
Q_SIGNALS:
    void placesChanged();
    void ticked();
private:
    QDateTime now() const;
    void save();
    void schedule();
    QStringList m_places, m_all;
    QString m_here;
    QDateTime m_fixed;
    QTimer m_timer;
    int m_revision = 0;
};
