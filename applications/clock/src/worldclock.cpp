// Nuke Clock: the time in other places. MIT.
#include "worldclock.h"
#include <QLocale>
#include <QSettings>
#include <QTimeZone>

WorldClock::WorldClock(QObject *parent)
    : QObject(parent), m_here(QString::fromLatin1(QTimeZone::systemTimeZoneId())),
      m_fixed(QDateTime::fromString(qEnvironmentVariable("NUKE_CLOCK_NOW"), Qt::ISODate))
{
    const QList<QByteArray> ids = QTimeZone::availableTimeZoneIds();
    for (const QByteArray &id : ids) {
        // Places and UTC; not "UTC+03:00", "Etc/GMT-3" and old names.
        if ((id.contains('/') && !id.startsWith("Etc/") && !id.startsWith("SystemV/") && !id.startsWith("US/")
             && !id.startsWith("Canada/") && !id.startsWith("Brazil/") && !id.startsWith("Mexico/") && !id.startsWith("Chile/")) || id == "UTC")
            m_all.append(QString::fromLatin1(id));
    }
    const QStringList saved = QSettings(QStringLiteral("nukeos"), QStringLiteral("clock")).value(QStringLiteral("places")).toStringList();
    for (const QString &zone : saved) {
        if (QTimeZone(zone.toLatin1()).isValid() && !m_places.contains(zone))
            m_places.append(zone);
    }
    m_timer.setSingleShot(true);
    m_timer.setTimerType(Qt::PreciseTimer);
    connect(&m_timer, &QTimer::timeout, this, [this] {
        ++m_revision;
        Q_EMIT ticked();
        schedule();
    });
    schedule();
}

// On the second, not some time within it.
void WorldClock::schedule()
{
    if (!m_fixed.isValid())
        m_timer.start(1005 - QTime::currentTime().msec());
}

QDateTime WorldClock::now() const { return m_fixed.isValid() ? m_fixed.toUTC() : QDateTime::currentDateTimeUtc(); }

QString WorldClock::city(const QString &zone)
{
    return zone.section(QLatin1Char('/'), -1).replace(QLatin1Char('_'), QLatin1Char(' '));
}

QString WorldClock::difference(int seconds)
{
    const int minutes = qAbs(seconds) / 60, h = minutes / 60, m = minutes % 60;
    if (minutes == 0)
        return tr("Same time");
    const QString length = m == 0 ? tr("%1 h").arg(h) : h == 0 ? tr("%1 min").arg(m) : tr("%1 h %2 min").arg(h).arg(m);
    return seconds > 0 ? tr("%1 ahead").arg(length) : tr("%1 behind").arg(length);
}

QVariantMap WorldClock::at(const QString &zone) const
{
    const QTimeZone there(zone.toLatin1()), here(m_here.toLatin1());
    const QDateTime utc = now();
    const QDateTime t = there.isValid() ? utc.toTimeZone(there) : utc.toLocalTime();
    const QDateTime local = here.isValid() ? utc.toTimeZone(here) : utc.toLocalTime();
    const qint64 days = local.date().daysTo(t.date());
    const bool half = QLocale().timeFormat(QLocale::ShortFormat).contains(QLatin1Char('a'), Qt::CaseInsensitive);
    return {{QStringLiteral("city"), city(zone)},
            {QStringLiteral("region"), zone.contains(QLatin1Char('/')) ? city(zone.section(QLatin1Char('/'), 0, 0)) : QString()},
            {QStringLiteral("time"), half ? QStringLiteral("%1:%2").arg((t.time().hour() + 11) % 12 + 1).arg(t.time().minute(), 2, 10, QLatin1Char('0'))
                                          : t.time().toString(QStringLiteral("HH:mm"))},
            {QStringLiteral("suffix"), half ? QLocale().toString(t.time(), QStringLiteral("AP")) : QString()},
            {QStringLiteral("date"), QLocale().toString(t.date(), QStringLiteral("dddd, d MMMM"))},
            {QStringLiteral("day"), days == 0 ? tr("Today") : days > 0 ? tr("Tomorrow") : tr("Yesterday")},
            {QStringLiteral("difference"), difference(t.offsetFromUtc() - local.offsetFromUtc())},
            {QStringLiteral("hour"), t.time().hour()},
            {QStringLiteral("minute"), t.time().minute()},
            {QStringLiteral("second"), t.time().second()},
            {QStringLiteral("light"), t.time().hour() >= 7 && t.time().hour() < 19}};
}

QVariantList WorldClock::search(const QString &words) const
{
    const QString w = words.trimmed().replace(QLatin1Char(' '), QLatin1Char('_'));
    QVariantList first, rest;
    for (const QString &zone : m_all) {
        if (m_places.contains(zone) || !zone.contains(w, Qt::CaseInsensitive))
            continue;
        const QVariantMap entry{{QStringLiteral("zone"), zone}, {QStringLiteral("city"), city(zone)},
                                {QStringLiteral("region"), city(zone.section(QLatin1Char('/'), 0, 0))}};
        (zone.section(QLatin1Char('/'), -1).startsWith(w, Qt::CaseInsensitive) ? first : rest).append(entry);
    }
    return first + rest;
}

void WorldClock::add(const QString &zone)
{
    if (m_places.contains(zone) || !QTimeZone(zone.toLatin1()).isValid())
        return;
    m_places.append(zone);
    save();
}

void WorldClock::remove(const QString &zone)
{
    if (m_places.removeAll(zone) > 0)
        save();
}

void WorldClock::move(const QString &zone, int by)
{
    const qsizetype from = m_places.indexOf(zone), to = from + by;
    if (from < 0 || to < 0 || to >= m_places.size())
        return;
    m_places.move(from, to);
    save();
}

void WorldClock::save()
{
    QSettings(QStringLiteral("nukeos"), QStringLiteral("clock")).setValue(QStringLiteral("places"), m_places);
    Q_EMIT placesChanged();
}
