// Nuke Calendar: one event, and reading and writing it as iCalendar. MIT.
#include "event.h"
#include <QHash>
#include <QStringList>
#include <QTimeZone>
#include <QUuid>

static QDate stepped(QDate first, const QString &repeat, int n)
{
    if (repeat == QLatin1String("daily"))
        return first.addDays(n);
    if (repeat == QLatin1String("weekly"))
        return first.addDays(7LL * n);
    return repeat == QLatin1String("monthly") ? first.addMonths(n) : first.addYears(n);
}

bool Event::crowdsItself() const
{
    const qint64 period = repeat == QLatin1String("daily") ? 1 : repeat == QLatin1String("weekly") ? 7 : repeat == QLatin1String("monthly") ? 28 : 365;
    return !repeat.isEmpty() && start.secsTo(end) > 31 * period * 86400;
}

QList<QDateTime> Event::starts(QDate from, QDate to) const
{
    QList<QDateTime> out;
    if (!isValid() || from > to)
        return out;
    const qint64 length = start.secsTo(end);
    const auto touches = [&](const QDateTime &s) {
        const QDateTime e = s.addSecs(length);
        // Something that ends at midnight does not reach the next day.
        const QDate last = e > s && e.time() == QTime(0, 0) ? e.date().addDays(-1) : e.date();
        return s.date() <= to && last >= from;
    };
    if (repeat.isEmpty() || crowdsItself()) {
        if (touches(start))
            out.append(start);
        return out;
    }
    const QDate first = start.date();
    // Begin shortly before the first day that can matter.
    const qint64 days = first.daysTo(from) - length / 86400 - 1;
    int n = 0;
    if (days > 0)
        n = repeat == QLatin1String("daily") ? int(days) : repeat == QLatin1String("weekly") ? int(days / 7)
            : repeat == QLatin1String("monthly") ? int(days / 31) : int(days / 366);
    for (;; ++n) {
        const QDate day = stepped(first, repeat, n);
        if (!day.isValid() || day > to || (until.isValid() && day > until))
            break;
        // The 31st and 29 February are left out where they do not exist.
        if ((repeat == QLatin1String("monthly") || repeat == QLatin1String("yearly")) && day.day() != first.day())
            continue;
        const QDateTime s(day, start.time(), QTimeZone::UTC);
        if (touches(s))
            out.append(s);
    }
    return out;
}

namespace Ics {

static QByteArray escaped(const QString &text)
{
    QString t = text;
    t.replace(QLatin1Char('\\'), QLatin1String("\\\\")).replace(QLatin1Char(';'), QLatin1String("\\;"))
        .replace(QLatin1Char(','), QLatin1String("\\,")).remove(QLatin1Char('\r')).replace(QLatin1Char('\n'), QLatin1String("\\n"));
    return t.toUtf8();
}

static QString unescaped(const QByteArray &value)
{
    const QString t = QString::fromUtf8(value);
    QString out;
    for (qsizetype i = 0; i < t.size(); ++i) {
        if (t.at(i) == QLatin1Char('\\') && i + 1 < t.size()) {
            const QChar c = t.at(++i);
            out += c == QLatin1Char('n') || c == QLatin1Char('N') ? QLatin1Char('\n') : c;
        } else {
            out += t.at(i);
        }
    }
    return out;
}

// Lines are at most 75 bytes; a longer one goes on after a line break and a
// space, never inside a UTF-8 character.
static void put(QByteArray &out, const QByteArray &line)
{
    qsizetype at = 0, room = 75;
    while (line.size() - at > room) {
        qsizetype cut = at + room;
        while (cut > at + 1 && (uchar(line.at(cut)) & 0xC0) == 0x80)
            --cut;
        out += line.mid(at, cut - at) + "\r\n ";
        at = cut;
        room = 74;
    }
    out += line.mid(at) + "\r\n";
}

// "20261210", "20261210T090000" or with a Z; `zone` is the TZID parameter.
static QDateTime moment(const QByteArray &value, const QByteArray &zone, bool *dateOnly)
{
    const QString v = QString::fromLatin1(value.trimmed());
    *dateOnly = v.size() == 8;
    const QDate date = QDate::fromString(v.left(8), QStringLiteral("yyyyMMdd"));
    if (*dateOnly)
        return date.isValid() ? QDateTime(date, QTime(0, 0), QTimeZone::UTC) : QDateTime();
    QTime time = QTime::fromString(v.mid(9, 6), QStringLiteral("HHmmss"));
    if (!date.isValid() || !time.isValid())
        return {};
    const QTimeZone from = v.endsWith(QLatin1Char('Z')) ? QTimeZone(QTimeZone::UTC) : QTimeZone(zone);
    if (!zone.isEmpty() || v.endsWith(QLatin1Char('Z'))) {
        if (from.isValid()) {
            const QDateTime here = QDateTime(date, time, from).toLocalTime();
            return QDateTime(here.date(), here.time(), QTimeZone::UTC);
        }
    }
    return QDateTime(date, time, QTimeZone::UTC);
}

// "P1DT2H30M", in seconds; -1 if it is none, more than MAX_DURATION if too long.
static qint64 duration(const QByteArray &value)
{
    qint64 total = 0, number = 0;
    if (!value.startsWith('P'))
        return -1;
    for (char c : value.mid(1)) {
        if (c >= '0' && c <= '9') {
            number = number * 10 + (c - '0');
            if (number > MAX_DURATION)
                return MAX_DURATION + 1;
            continue;
        }
        const qint64 unit = c == 'W' ? 604800 : c == 'D' ? 86400 : c == 'H' ? 3600 : c == 'M' ? 60 : c == 'S' ? 1 : 0;
        total += number * unit;   // both are at most MAX_DURATION here: no overflow
        if (total > MAX_DURATION)
            return MAX_DURATION + 1;
        number = 0;
    }
    return total;
}

// What Nuke Calendar can show of a repeat rule. False: not this one.
static bool repeatRule(const QByteArray &rule, Event &event)
{
    QHash<QByteArray, QByteArray> parts;
    const QList<QByteArray> fields = rule.toUpper().split(';');
    for (const QByteArray &f : fields)
        parts.insert(f.left(f.indexOf('=')), f.mid(f.indexOf('=') + 1));
    const QString repeat = QString::fromLatin1(parts.take("FREQ")).toLower();
    if (repeat != QLatin1String("daily") && repeat != QLatin1String("weekly") && repeat != QLatin1String("monthly") && repeat != QLatin1String("yearly"))
        return false;
    parts.remove("WKST");
    if (parts.value("INTERVAL") == "1")
        parts.remove("INTERVAL");
    // Rules that only repeat what the start already says.
    static const char *const days[] = {"MO", "TU", "WE", "TH", "FR", "SA", "SU"};
    const QDate first = event.start.date();
    if (repeat == QLatin1String("weekly") && parts.value("BYDAY") == days[first.dayOfWeek() - 1])
        parts.remove("BYDAY");
    if (repeat != QLatin1String("weekly") && parts.value("BYMONTHDAY") == QByteArray::number(first.day()))
        parts.remove("BYMONTHDAY");
    if (repeat == QLatin1String("yearly") && parts.value("BYMONTH") == QByteArray::number(first.month()))
        parts.remove("BYMONTH");
    QDate until;
    if (parts.contains("UNTIL")) {
        bool dateOnly = false;
        until = moment(parts.take("UNTIL"), {}, &dateOnly).date();
        if (!until.isValid())
            return false;
    } else if (parts.contains("COUNT")) {
        const int count = parts.take("COUNT").toInt();
        if (count < 1)
            return false;
        until = stepped(first, repeat, qMin(count, 4000000) - 1);   // 10,000 years of days
        if (until.year() > 9999)
            until = QDate();   // for ever; the file has four digits for a year
        // Counting skips days that do not exist, adding months does not.
        else if (until.day() != first.day() && repeat != QLatin1String("daily") && repeat != QLatin1String("weekly"))
            return false;
    }
    if (!parts.isEmpty())
        return false;
    event.repeat = repeat;
    event.until = until;
    if (event.crowdsItself()) {
        event.repeat.clear();
        event.until = QDate();
        return false;
    }
    return true;
}

Result read(const QByteArray &text)
{
    Result result;
    QByteArray joined = text;
    joined.replace("\r\n", "\n").replace("\n ", "").replace("\n\t", "");
    bool inside = false, startIsDate = false, endIsDate = false;
    int nested = 0;   // an alarm inside an event has its own DESCRIPTION
    qint64 length = -1;
    QByteArray rule;
    QString instance;
    bool exceptions = false;
    Event e;
    const QList<QByteArray> lines = joined.split('\n');
    for (const QByteArray &line : lines) {
        // NAME;PARAM=VALUE;...:VALUE, where a quoted parameter may hold a colon
        qsizetype colon = -1;
        bool quoted = false;
        for (qsizetype i = 0; i < line.size() && colon < 0; ++i) {
            if (line.at(i) == '"')
                quoted = !quoted;
            else if (line.at(i) == ':' && !quoted)
                colon = i;
        }
        if (colon < 1)
            continue;
        QList<QByteArray> head = line.left(colon).split(';');
        const QByteArray name = head.takeFirst().toUpper(), value = line.mid(colon + 1);
        if (name == "BEGIN") {
            const QByteArray what = value.trimmed().toUpper();
            if (what == "VCALENDAR")
                result.valid = true;
            else if (what == "VEVENT" && !inside) {
                inside = true;
                nested = 0;
                e = Event();
                length = -1;
                rule.clear();
                instance.clear();
                exceptions = startIsDate = endIsDate = false;
            } else if (inside)
                ++nested;
            continue;
        }
        if (!inside)
            continue;
        if (name == "END") {
            if (nested > 0) {
                --nested;
                continue;
            }
            inside = false;
            e.allDay = startIsDate;
            if (!e.end.isValid() && e.start.isValid())
                e.end = length >= 0 ? e.start.addSecs(length) : e.allDay ? e.start.addDays(1) : e.start;
            if (e.allDay && e.end <= e.start)
                e.end = e.start.addDays(1);
            if (!e.isValid() || length > MAX_DURATION) {
                ++result.skipped;
                continue;
            }
            if ((!rule.isEmpty() && !repeatRule(rule, e)) || exceptions)
                ++result.simplified;
            if (e.uid.isEmpty())
                e.uid = QUuid::createUuid().toString(QUuid::WithoutBraces);
            // A changed repeat has the UID of its series: keep both.
            else if (!instance.isEmpty())
                e.uid += QLatin1Char('/') + instance;
            if (result.events.size() >= MAX_EVENTS) {
                result.tooMany = true;
                return result;
            }
            result.events.append(e);
            continue;
        }
        if (nested > 0)
            continue;
        QByteArray zone;
        for (const QByteArray &p : std::as_const(head)) {
            if (p.toUpper().startsWith("TZID="))
                zone = p.mid(5).replace("\"", "");
        }
        if (name == "UID")
            e.uid = QString::fromUtf8(value.trimmed());
        else if (name == "SUMMARY")
            e.title = unescaped(value);
        else if (name == "LOCATION")
            e.location = unescaped(value);
        else if (name == "DESCRIPTION")
            e.notes = unescaped(value);
        else if (name == "X-NUKE-COLOR")
            e.color = QString::fromLatin1(value.trimmed());
        else if (name == "DTSTART")
            e.start = moment(value, zone, &startIsDate);
        else if (name == "DTEND")
            e.end = moment(value, zone, &endIsDate);
        else if (name == "DURATION")
            length = duration(value.trimmed());
        else if (name == "RRULE")
            rule = value.trimmed();
        else if (name == "EXDATE" || name == "RDATE" || name == "RECURRENCE-ID") {
            exceptions = true;
            if (name == "RECURRENCE-ID")
                instance = QString::fromLatin1(value.trimmed());
        }
    }
    return result;
}

QByteArray write(const QList<Event> &events)
{
    const QByteArray now = QDateTime::currentDateTimeUtc().toString(QStringLiteral("yyyyMMdd'T'HHmmss'Z'")).toLatin1();
    QByteArray out;
    put(out, "BEGIN:VCALENDAR");
    put(out, "VERSION:2.0");
    put(out, "PRODID:-//Nuke OS//Nuke Calendar//EN");
    for (const Event &e : events) {
        const auto stamp = [&e](const QDateTime &t) {
            return e.allDay ? ";VALUE=DATE:" + t.toString(QStringLiteral("yyyyMMdd")).toLatin1()
                            : ":" + t.toString(QStringLiteral("yyyyMMdd'T'HHmmss")).toLatin1();
        };
        put(out, "BEGIN:VEVENT");
        put(out, "UID:" + e.uid.toUtf8());
        put(out, "DTSTAMP:" + now);
        put(out, "DTSTART" + stamp(e.start));
        put(out, "DTEND" + stamp(e.end));
        put(out, "SUMMARY:" + escaped(e.title));
        if (!e.location.isEmpty())
            put(out, "LOCATION:" + escaped(e.location));
        if (!e.notes.isEmpty())
            put(out, "DESCRIPTION:" + escaped(e.notes));
        if (!e.repeat.isEmpty()) {
            QByteArray rule = "RRULE:FREQ=" + e.repeat.toUpper().toLatin1();
            if (e.until.isValid())
                rule += ";UNTIL=" + e.until.toString(QStringLiteral("yyyyMMdd")).toLatin1() + (e.allDay ? "" : "T235959");
            put(out, rule);
        }
        if (!e.color.isEmpty())
            put(out, "X-NUKE-COLOR:" + e.color.toLatin1());
        put(out, "END:VEVENT");
    }
    put(out, "END:VCALENDAR");
    return out;
}
}
