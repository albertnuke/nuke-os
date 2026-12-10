// Nuke Calendar: dates as text for QML, in the user's own formats. MIT.
#pragma once
#include <QObject>
#include <QTimer>
#include <QVariantList>
#include <QtQml/qqmlregistration.h>

class Dates : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    Q_PROPERTY(QString today READ today NOTIFY ticked FINAL)
    Q_PROPERTY(int minute READ minute NOTIFY ticked FINAL)         // of the day
    Q_PROPERTY(QStringList weekdays READ weekdays CONSTANT FINAL)  // short names, first day of the week first
public:
    explicit Dates(QObject *parent = nullptr);
    QString today() const;
    int minute() const;
    QStringList weekdays() const;
    Q_INVOKABLE QString addDays(const QString &date, int days) const;
    Q_INVOKABLE QString addMonths(const QString &date, int months) const;
    Q_INVOKABLE QString weekStart(const QString &date) const;
    Q_INVOKABLE int day(const QString &date) const;
    Q_INVOKABLE bool sameMonth(const QString &a, const QString &b) const;
    Q_INVOKABLE bool weekend(const QString &date) const;
    Q_INVOKABLE int week(const QString &date) const;                // ISO week number
    Q_INVOKABLE QStringList monthGrid(const QString &date) const;   // six weeks around its month
    Q_INVOKABLE QString format(const QString &date, const QString &format) const;
    Q_INVOKABLE QString longDate(const QString &date) const;
    Q_INVOKABLE QString time(const QString &time) const;            // "14:00" as the user reads it
    Q_INVOKABLE QString hour(int hour) const;                       // "14:00" or "2 PM"
    Q_INVOKABLE QString parseTime(const QString &typed) const;      // "9", "930", "9:30 pm" as "HH:mm", or ""
    Q_INVOKABLE int minutes(const QString &time) const;             // since midnight
    Q_INVOKABLE QString addMinutes(const QString &time, int minutes) const;   // stops before midnight
Q_SIGNALS:
    void ticked();
private:
    QTimer m_timer;
};
