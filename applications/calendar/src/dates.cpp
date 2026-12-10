// Nuke Calendar: dates as text for QML, in the user's own formats. MIT.
#include "dates.h"
#include <QDateTime>
#include <QLocale>
#include <QRegularExpression>

static QDate read(const QString &s) { return QDate::fromString(s, Qt::ISODate); }
static QString text(QDate d) { return d.toString(Qt::ISODate); }
static const QString hhmm = QStringLiteral("HH:mm");

// NUKE_CALENDAR_NOW=2026-12-10T10:20 stops the clock (screenshots, tests).
static QDateTime now()
{
    static const QDateTime fixed = QDateTime::fromString(qEnvironmentVariable("NUKE_CALENDAR_NOW"), Qt::ISODate);
    return fixed.isValid() ? fixed : QDateTime::currentDateTime();
}

Dates::Dates(QObject *parent) : QObject(parent)
{
    m_timer.setInterval(15000);
    connect(&m_timer, &QTimer::timeout, this, &Dates::ticked);
    m_timer.start();
}

QString Dates::today() const { return text(now().date()); }
int Dates::minute() const { return now().time().hour() * 60 + now().time().minute(); }
QString Dates::addDays(const QString &date, int days) const { return text(read(date).addDays(days)); }
QString Dates::addMonths(const QString &date, int months) const { return text(read(date).addMonths(months)); }
int Dates::day(const QString &date) const { return read(date).day(); }
int Dates::week(const QString &date) const { return read(date).weekNumber(); }
bool Dates::weekend(const QString &date) const { return !QLocale().weekdays().contains(Qt::DayOfWeek(read(date).dayOfWeek())); }
QString Dates::format(const QString &date, const QString &format) const { return QLocale().toString(read(date), format); }
QString Dates::longDate(const QString &date) const { return QLocale().toString(read(date), QLocale::LongFormat); }

bool Dates::sameMonth(const QString &a, const QString &b) const { return a.left(7) == b.left(7); }

QStringList Dates::weekdays() const
{
    QStringList out;
    for (int i = 0; i < 7; ++i)
        out.append(QLocale().standaloneDayName((QLocale().firstDayOfWeek() - 1 + i) % 7 + 1, QLocale::ShortFormat));
    return out;
}

QString Dates::weekStart(const QString &date) const
{
    const QDate d = read(date);
    return text(d.addDays(-((d.dayOfWeek() - QLocale().firstDayOfWeek() + 7) % 7)));
}

QStringList Dates::monthGrid(const QString &date) const
{
    const QDate d = read(date), start = read(weekStart(text(QDate(d.year(), d.month(), 1))));
    QStringList out;
    for (int i = 0; i < 42; ++i)
        out.append(text(start.addDays(i)));
    return out;
}

QString Dates::time(const QString &time) const
{
    const QTime t = QTime::fromString(time, hhmm);
    // Some locales' short format has seconds (C).
    return QLocale().timeFormat(QLocale::ShortFormat).contains(QLatin1Char('s')) ? time : QLocale().toString(t, QLocale::ShortFormat);
}

QString Dates::hour(int hour) const
{
    const QString format = QLocale().timeFormat(QLocale::ShortFormat);
    const QTime t(hour, 0);
    return format.contains(QLatin1Char('a'), Qt::CaseInsensitive) ? QLocale().toString(t, QStringLiteral("h AP")) : t.toString(hhmm);
}

QString Dates::parseTime(const QString &typed) const
{
    const QTime local = QLocale().toTime(typed.trimmed(), QLocale::ShortFormat);
    if (local.isValid())
        return local.toString(hhmm);
    static const QRegularExpression pattern(QStringLiteral("^(\\d{1,2})[:.h ]?(\\d{2})?\\s*([ap])?\\.?(m)?\\.?$"), QRegularExpression::CaseInsensitiveOption);
    const QRegularExpressionMatch m = pattern.match(typed.trimmed());
    if (!m.hasMatch())
        return {};
    int hour = m.captured(1).toInt();
    const QString half = m.captured(3).toLower();
    if (!half.isEmpty()) {
        if (hour < 1 || hour > 12)
            return {};
        hour = hour % 12 + (half == QLatin1String("p") ? 12 : 0);
    }
    const QTime t(hour, m.captured(2).toInt());
    return t.isValid() ? t.toString(hhmm) : QString();
}

int Dates::minutes(const QString &time) const
{
    const QTime t = QTime::fromString(time, hhmm);
    return t.hour() * 60 + t.minute();
}

QString Dates::addMinutes(const QString &time, int minutes) const
{
    const QTime t = QTime::fromString(time, hhmm);
    const int at = qBound(0, t.hour() * 60 + t.minute() + minutes, 1439);
    return QTime(at / 60, at % 60).toString(hhmm);
}
