// Nuke Calendar: repeats, iCalendar both ways. MIT.
#include "event.h"
#include <QElapsedTimer>
#include <QTest>
#include <QTimeZone>

static QDateTime at(int y, int m, int d, int h = 0, int min = 0) { return QDateTime(QDate(y, m, d), QTime(h, min), QTimeZone::UTC); }

static Event timed(const QDateTime &start, int minutes, const QString &repeat = {})
{
    Event e;
    e.uid = QStringLiteral("u");
    e.title = QStringLiteral("t");
    e.start = start;
    e.end = start.addSecs(minutes * 60);
    e.repeat = repeat;
    return e;
}

static QByteArray ics(const QByteArray &body) { return "BEGIN:VCALENDAR\r\nBEGIN:VEVENT\r\n" + body + "END:VEVENT\r\nEND:VCALENDAR\r\n"; }

class TestEvent : public QObject
{
    Q_OBJECT
private slots:
    void changedRepeat()
    {
        const Ics::Result r = Ics::read("BEGIN:VCALENDAR\r\nBEGIN:VEVENT\r\nUID:a\r\nSUMMARY:Choir\r\nDTSTART:20261201T190000\r\nRRULE:FREQ=WEEKLY\r\nEND:VEVENT\r\n"
                                        "BEGIN:VEVENT\r\nUID:a\r\nRECURRENCE-ID:20261208T190000\r\nSUMMARY:Choir, late\r\nDTSTART:20261208T200000\r\nEND:VEVENT\r\nEND:VCALENDAR\r\n");
        QCOMPARE(r.events.size(), 2);
        QCOMPARE(r.events.at(0).uid, QStringLiteral("a"));
        QVERIFY(r.events.at(1).uid != r.events.at(0).uid);   // or it would replace the series
        QCOMPARE(r.simplified, 1);
    }
    void initTestCase() { qputenv("TZ", "America/Toronto"); }

    void single()
    {
        const Event e = timed(at(2026, 12, 10, 23), 120);
        QCOMPARE(e.starts(QDate(2026, 12, 10), QDate(2026, 12, 10)).size(), 1);
        QCOMPARE(e.starts(QDate(2026, 12, 11), QDate(2026, 12, 11)).size(), 1);
        QCOMPARE(e.starts(QDate(2026, 12, 12), QDate(2026, 12, 12)).size(), 0);
        // until midnight is not the next day
        QCOMPARE(timed(at(2026, 12, 10, 23), 60).starts(QDate(2026, 12, 11), QDate(2026, 12, 11)).size(), 0);
    }
    void repeats()
    {
        QCOMPARE(timed(at(2020, 1, 1, 9), 30, "daily").starts(QDate(2026, 12, 1), QDate(2026, 12, 31)).size(), 31);
        const auto weekly = timed(at(2020, 1, 1, 9), 30, "weekly").starts(QDate(2026, 12, 1), QDate(2026, 12, 31));
        QCOMPARE(weekly.size(), 5);
        QCOMPARE(weekly.first(), at(2026, 12, 2, 9));
        QCOMPARE(timed(at(2030, 1, 1, 9), 30, "daily").starts(QDate(2026, 12, 1), QDate(2026, 12, 31)).size(), 0);
        // the 31st only where there is one; 29 February in leap years
        QCOMPARE(timed(at(2026, 1, 31), 30, "monthly").starts(QDate(2026, 1, 1), QDate(2026, 12, 31)).size(), 7);
        QCOMPARE(timed(at(2024, 2, 29), 30, "yearly").starts(QDate(2024, 1, 1), QDate(2032, 12, 31)).size(), 3);
        Event e = timed(at(2026, 12, 1, 9), 30, "daily");
        e.until = QDate(2026, 12, 5);
        QCOMPARE(e.starts(QDate(2026, 12, 1), QDate(2026, 12, 31)).size(), 5);
        // A long one reaches into the range from before it
        QCOMPARE(timed(at(2020, 1, 1), 3 * 1440, "yearly").starts(QDate(2026, 1, 3), QDate(2026, 1, 3)).size(), 1);
    }
    void roundTrip()
    {
        Event e = timed(at(2026, 12, 10, 9, 30), 45, "weekly");
        e.title = QString::fromUtf8("Überraschung; a, b \\ c \xF0\x9F\x8E\x89 ").repeated(6);
        e.notes = QStringLiteral("one\ntwo");
        e.location = QStringLiteral("Room 1");
        e.color = QStringLiteral("rose");
        e.until = QDate(2027, 3, 1);
        Event day = timed(at(2026, 12, 24), 3 * 1440);
        day.uid = QStringLiteral("v");
        day.allDay = true;
        const QByteArray out = Ics::write({e, day});
        for (const QByteArray &line : out.split('\n'))
            QVERIFY(line.size() <= 76);   // 75 and the \r
        QVERIFY(QByteArray(out).replace("\r\n ", "").contains("SUMMARY:\xC3\x9C" "berraschung\\; a\\, b \\\\ c"));
        const Ics::Result r = Ics::read(out);
        QVERIFY(r.valid);
        QCOMPARE(r.events.size(), 2);
        QCOMPARE(r.skipped + r.simplified, 0);
        const Event &b = r.events.at(0);
        QCOMPARE(b.title, e.title);
        QCOMPARE(b.notes, e.notes);
        QCOMPARE(b.location, e.location);
        QCOMPARE(b.color, e.color);
        QCOMPARE(b.start, e.start);
        QCOMPARE(b.end, e.end);
        QCOMPARE(b.repeat, e.repeat);
        QCOMPARE(b.until, e.until);
        QVERIFY(r.events.at(1).allDay);
        QCOMPARE(r.events.at(1).end, at(2026, 12, 27));
    }
    void foreignTimes()
    {
        Ics::Result r = Ics::read(ics("DTSTART:20261210T140000Z\r\nDURATION:PT1H30M\r\nSUMMARY:x\r\n"));
        QCOMPARE(r.events.at(0).start, at(2026, 12, 10, 9));   // Toronto
        QCOMPARE(r.events.at(0).end, at(2026, 12, 10, 10, 30));
        QVERIFY(!r.events.at(0).uid.isEmpty());
        r = Ics::read(ics("DTSTART;TZID=\"Europe/Berlin\":20261210T150000\r\nDTEND;TZID=Europe/Berlin:20261210T160000\r\n"));
        QCOMPARE(r.events.at(0).start, at(2026, 12, 10, 9));
        r = Ics::read(ics("DTSTART;TZID=Nowhere:20261210T150000\r\n"));
        QCOMPARE(r.events.at(0).start, at(2026, 12, 10, 15));
    }
    void rules()
    {
        // 10 December 2026 is a Thursday
        Ics::Result r = Ics::read(ics("DTSTART:20261210T090000\r\nRRULE:FREQ=WEEKLY;BYDAY=TH;COUNT=3;WKST=MO\r\n"));
        QCOMPARE(r.simplified, 0);
        QCOMPARE(r.events.at(0).until, QDate(2026, 12, 24));
        r = Ics::read(ics("DTSTART:20261210T090000\r\nRRULE:FREQ=WEEKLY;BYDAY=TU,TH\r\n"));
        QCOMPARE(r.simplified, 1);
        QCOMPARE(r.events.at(0).repeat, QString());
        r = Ics::read(ics("DTSTART:20261210T090000\r\nRRULE:FREQ=DAILY;INTERVAL=2\r\n"));
        QCOMPARE(r.simplified, 1);
    }
    void oddInput()
    {
        QVERIFY(!Ics::read("hello").valid);
        QVERIFY(Ics::read("").events.isEmpty());
        const Ics::Result r = Ics::read(ics("SUMMARY:no date\r\n"));
        QCOMPARE(r.skipped, 1);
        // an alarm's text is not the event's
        const Ics::Result a = Ics::read(ics("DTSTART:20261210\r\nDESCRIPTION:mine\r\nBEGIN:VALARM\r\nDESCRIPTION:alarm\r\nEND:VALARM\r\nSUMMARY:s\r\n"));
        QCOMPARE(a.events.at(0).notes, QStringLiteral("mine"));
        QCOMPARE(a.events.at(0).title, QStringLiteral("s"));
        QVERIFY(a.events.at(0).allDay);
    }
    // Files made to hang the window. Each must be read and shown at once.
    void hugeDuration()
    {
        for (const QByteArray &d : {QByteArray("P99999999999999999999W"), QByteArray("P999999999W"), QByteArray("P11000D"),
                                    "P" + QByteArray("999999999W").repeated(20000), "P" + QByteArray("1D").repeated(20000)}) {
            const Ics::Result r = Ics::read(ics("DTSTART:20261210T090000\r\nDURATION:" + d + "\r\nRRULE:FREQ=DAILY\r\n"));
            QCOMPARE(r.skipped, 1);
            QVERIFY(r.events.isEmpty());
        }
        const Ics::Result ok = Ics::read(ics("DTSTART:20261210T090000\r\nDURATION:P" + QByteArray("1S").repeated(5000) + "\r\n"));
        QCOMPARE(ok.events.at(0).end, ok.events.at(0).start.addSecs(5000));
    }
    void overlappingItself()
    {
        // ten years long, every day: thousands of them on each day of the view
        const Ics::Result r = Ics::read(ics("DTSTART:20200101T090000\r\nDURATION:P3650D\r\nRRULE:FREQ=DAILY\r\n"));
        QCOMPARE(r.simplified, 1);
        QCOMPARE(r.events.at(0).repeat, QString());
        QCOMPARE(r.events.at(0).starts(QDate(2026, 12, 1), QDate(2026, 12, 31)).size(), 1);
        Event e = timed(at(1, 1, 1), 0, "daily");
        e.end = at(9999, 1, 1);
        QCOMPARE(e.starts(QDate(2026, 12, 1), QDate(2026, 12, 31)).size(), 1);
        // two days long, every day, is fine
        QCOMPARE(timed(at(2026, 1, 1), 2 * 1440, "daily").starts(QDate(2026, 12, 10), QDate(2026, 12, 10)).size(), 2);
    }
    void fromTheYearOne()
    {
        QElapsedTimer clock;
        clock.start();
        for (const char *freq : {"DAILY", "WEEKLY", "MONTHLY", "YEARLY"}) {
            const Ics::Result r = Ics::read(ics("DTSTART:00010101T090000\r\nRRULE:FREQ=" + QByteArray(freq) + "\r\n"));
            QCOMPARE(r.events.size(), 1);
            for (int i = 0; i < 200; ++i)
                QVERIFY(!r.events.at(0).starts(QDate(2026, 1, 1), QDate(2026, 1, 31)).isEmpty());
        }
        QVERIFY2(clock.elapsed() < 2000, qPrintable(QString::number(clock.elapsed())));
    }
    void hugeCount()
    {
        for (const char *freq : {"DAILY", "WEEKLY", "MONTHLY", "YEARLY"}) {
            const Ics::Result r = Ics::read(ics("DTSTART:20261210T090000\r\nRRULE:FREQ=" + QByteArray(freq) + ";COUNT=2147483647\r\n"));
            QCOMPARE(r.simplified, 0);
            QVERIFY(!r.events.at(0).until.isValid());
        }
    }
    void tooManyEvents()
    {
        const Ics::Result r = Ics::read("BEGIN:VCALENDAR\n" + QByteArray("BEGIN:VEVENT\nDTSTART:20261210\nEND:VEVENT\n").repeated(Ics::MAX_EVENTS + 1));
        QVERIFY(r.tooMany);
        QCOMPARE(r.events.size(), Ics::MAX_EVENTS);
    }
};
QTEST_GUILESS_MAIN(TestEvent)
#include "tst_event.moc"
