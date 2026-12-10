// Nuke System Monitor: the /proc readers, on fixed text and on this system. MIT.
#include "procfs.h"
#include <QTest>
#include <unistd.h>

class TestProcfs : public QObject
{
    Q_OBJECT
private slots:
    void cpu()
    {
        const auto a = Procfs::cpuTimes("cpu  100 0 50 800 50 0 0 0 0 0\ncpu0 100 0 50 800 50 0 0 0 0 0\nintr 1\n");
        QCOMPARE(a.size(), 2);
        QCOMPARE(a.at(0).total, 1000u);
        QCOMPARE(a.at(0).busy, 150u);
        const auto b = Procfs::cpuTimes("cpu  150 0 75 850 75 0 0 0 0 0\n");
        QCOMPARE(Procfs::load(a.at(0), b.at(0)), 0.5);
        QCOMPARE(Procfs::load(b.at(0), a.at(0)), 0.0);
    }
    void memory()
    {
        const auto m = Procfs::memory("MemTotal:       16000 kB\nMemAvailable:    4000 kB\nHugePages_Total:       3\n");
        QCOMPARE(m.value("MemTotal"), 16000u * 1024);
        QCOMPARE(m.value("HugePages_Total"), 3u);
    }
    void traffic()
    {
        const auto n = Procfs::network("Inter-|   Receive\n face |bytes    packets\n  eth0: 1234 5 0 0 0 0 0 0 5678 9 0 0 0 0 0 0\n");
        QCOMPARE(n.size(), 1);
        QCOMPARE(n.value("eth0").in, 1234u);
        QCOMPARE(n.value("eth0").out, 5678u);
        const auto d = Procfs::disks("   8  0 sda 10 0 100 5 20 0 200 5 0 5 5 0 0 0 0\n");
        QCOMPARE(d.value("sda").in, 51200u);
        QCOMPARE(d.value("sda").out, 102400u);
    }
    void process()
    {
        const auto p = Procfs::process("42 (odd (name) x) S 1 42 42 0 -1 0 0 0 0 0 7 8 0 0 20 0 1 0 999 0 0\n");
        QVERIFY(p);
        QCOMPARE(p->pid, 42);
        QCOMPARE(p->name, QStringLiteral("odd (name) x"));
        QCOMPARE(p->state, 'S');
        QCOMPARE(p->ticks, 15u);
        QCOMPARE(p->startTime, 999u);
        QVERIFY(!Procfs::process(""));
        QVERIFY(!Procfs::process("42 (cut"));
    }
    void thisSystem()
    {
        QVERIFY(Procfs::cpuTimes(Procfs::read("/proc/stat")).size() >= 2);
        QVERIFY(Procfs::memory(Procfs::read("/proc/meminfo")).value("MemAvailable") > 0);
        const auto me = Procfs::process(Procfs::read("/proc/self/stat"));
        QVERIFY(me);
        QCOMPARE(me->pid, int(getpid()));
        QVERIFY(me->startTime > 0);
    }
};
QTEST_GUILESS_MAIN(TestProcfs)
#include "tst_procfs.moc"
