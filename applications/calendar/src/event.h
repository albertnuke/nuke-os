// Nuke Calendar: one event, and reading and writing it as iCalendar. MIT.
#pragma once
#include <QByteArray>
#include <QDateTime>
#include <QList>
#include <QString>

// Times are wall-clock times ("nine in the morning, wherever I am"), kept in
// QDateTimes marked UTC so that no daylight saving rule touches them. `end` is
// exclusive: an all-day event on the 4th ends on the 5th at 00:00.
struct Event {
    QString uid, title, location, notes, color;
    QDateTime start, end;
    bool allDay = false;
    QString repeat;   // "", daily, weekly, monthly or yearly
    QDate until;      // the last day it may start on; invalid: for ever

    bool isValid() const { return start.isValid() && end.isValid() && end >= start; }
    // So long that more than 31 of its repeats run at once, such as a daily event
    // of ten years. Nobody means that, and showing it takes for ever: it counts as
    // a single event.
    bool crowdsItself() const;
    // Where this event starts on days `from` to `to` or reaches into them.
    QList<QDateTime> starts(QDate from, QDate to) const;
};

namespace Ics {
constexpr qint64 MAX_DURATION = 10LL * 366 * 86400;   // seconds a DURATION may say
constexpr qint64 MAX_BYTES = 32 * 1024 * 1024;        // of a calendar file
constexpr int MAX_EVENTS = 50000;
struct Result {
    QList<Event> events;
    int skipped = 0;      // entries without a usable date, or with a DURATION beyond the limit
    int simplified = 0;   // repeat rules that Nuke Calendar cannot show: kept as a single event
    bool tooMany = false; // stopped at MAX_EVENTS
    bool valid = false;   // this is a calendar at all
};
Result read(const QByteArray &text);
QByteArray write(const QList<Event> &events);
}
