// Nuke Clock: the stopwatch, the timer and time zones. MIT.
#include "timekeeping.h"
#include "worldclock.h"
#include <QSignalSpy>
#include <QTest>

class TestTimekeeping : public QObject
{
    Q_OBJECT
private Q_SLOTS:
    void initTestCase()
    {
        qputenv("TZ", "America/Toronto");
        qputenv("NUKE_CLOCK_NOW", "2026-12-10T15:20:40Z");
        qputenv("XDG_CONFIG_HOME", "/nonexistent");
    }
    void text()
    {
        QCOMPARE(Stopwatch::text(0, true), QStringLiteral("00:00.00"));
        QCOMPARE(Stopwatch::text(83456, true), QStringLiteral("01:23.45"));
        QCOMPARE(Stopwatch::text(3723000, false), QStringLiteral("1:02:03"));
    }
    void stopwatch()
    {
        Uptime::setForTest(1000);
        Stopwatch s;
        s.lap();   // nothing to mark yet
        QVERIFY(s.laps().isEmpty());
        s.toggle();
        Uptime::setForTest(6000);
        s.lap();
        Uptime::setForTest(9000);
        s.lap();
        s.toggle();
        Uptime::setForTest(60000);   // paused
        QCOMPARE(s.elapsed(), 8000.0);
        s.toggle();
        Uptime::setForTest(62000);
        QCOMPARE(s.elapsed(), 10000.0);
        const QVariantMap newest = s.laps().constFirst().toMap();
        QCOMPARE(newest.value("number").toInt(), 2);
        QCOMPARE(newest.value("time").toDouble(), 3000.0);
        QVERIFY(newest.value("best").toBool());
        QVERIFY(s.laps().constLast().toMap().value("worst").toBool());
        s.reset();
        QCOMPARE(s.elapsed(), 0.0);
        QVERIFY(!s.running());
    }
    void countdown()
    {
        Uptime::setForTest(1000);
        Countdown c;
        QSignalSpy over(&c, &Countdown::finished);
        c.setSeconds(90);
        c.toggle();
        Uptime::setForTest(1500);
        c.check();
        QCOMPARE(c.text(), QStringLiteral("01:30"));   // rounded up
        Uptime::setForTest(31000);
        c.toggle();
        Uptime::setForTest(500000);   // paused: nothing runs out
        c.check();
        QCOMPARE(c.remaining(), 60000.0);
        c.toggle();
        c.add(60);
        QCOMPARE(c.remaining(), 120000.0);
        c.setSeconds(5);   // not while it runs
        QCOMPARE(c.seconds(), 150);
        Uptime::setForTest(619999);
        c.check();
        QCOMPARE(over.count(), 0);
        Uptime::setForTest(9000000);   // as after hours of suspend
        c.check();
        c.check();
        QCOMPARE(over.count(), 1);
        QVERIFY(!c.started());
        QCOMPARE(c.remaining(), 150000.0);   // ready to go again
    }
    void zones()
    {
        WorldClock w;
        const QVariantMap tokyo = w.at("Asia/Tokyo"), delhi = w.at("Asia/Kolkata");
        QCOMPARE(tokyo.value("hour").toInt(), 0);
        QCOMPARE(tokyo.value("day").toString(), QStringLiteral("Tomorrow"));
        QCOMPARE(tokyo.value("difference").toString(), QStringLiteral("14 h ahead"));
        QCOMPARE(tokyo.value("light").toBool(), false);
        QCOMPARE(delhi.value("difference").toString(), QStringLiteral("10 h 30 min ahead"));
        QCOMPARE(w.at("America/Los_Angeles").value("difference").toString(), QStringLiteral("3 h behind"));
        QCOMPARE(w.at("America/Argentina/Buenos_Aires").value("city").toString(), QStringLiteral("Buenos Aires"));
        QCOMPARE(w.search("new y").constFirst().toMap().value("zone").toString(), QStringLiteral("America/New_York"));
        w.add("Not/AZone");
        QVERIFY(w.places().isEmpty());
        w.add("Asia/Tokyo");
        w.add("Europe/Paris");
        w.move("Europe/Paris", -1);
        w.move("Europe/Paris", -1);   // already first
        QCOMPARE(w.places(), (QStringList{"Europe/Paris", "Asia/Tokyo"}));
    }
};
QTEST_GUILESS_MAIN(TestTimekeeping)
#include "tst_timekeeping.moc"
