// Nuke System Monitor: "ended" is said only of what has ended. Signals go to
// `sleep` processes started here. MIT.
#include "processes.h"
#include <QDir>
#include <QFile>
#include <QProcess>
#include <QSignalSpy>
#include <QTemporaryDir>
#include <QTest>
#include <sys/resource.h>

class TestProcesses : public QObject
{
    Q_OBJECT
    static quint64 startTime(qint64 pid)
    {
        const auto p = Procfs::process(Procfs::read(QStringLiteral("/proc/%1/stat").arg(pid)));
        return p ? p->startTime : 0;
    }
private slots:
    void life()
    {
        QProcess sleep;
        sleep.start("sleep", {"60"});
        QVERIFY(sleep.waitForStarted());
        const int pid = int(sleep.processId());
        const quint64 start = startTime(pid);
        QCOMPARE(Procfs::life(pid, start), Procfs::Life::Running);
        QCOMPARE(Procfs::life(pid, start + 1), Procfs::Life::Gone);   // the number was reused
        // It runs, but its stat is missing or not to be understood.
        QTemporaryDir proc;
        QCOMPARE(Procfs::life(pid, start, proc.path()), Procfs::Life::Unknown);
        QVERIFY(QDir(proc.path()).mkpath(QString::number(pid)));
        QFile stat(proc.filePath(QStringLiteral("%1/stat").arg(pid)));
        QVERIFY(stat.open(QIODevice::WriteOnly));
        stat.write("odd");
        stat.close();
        QCOMPARE(Procfs::life(pid, start, proc.path()), Procfs::Life::Unknown);
        sleep.terminate();
        QVERIFY(sleep.waitForFinished());
        QCOMPARE(Procfs::life(pid, start), Procfs::Life::Gone);
    }
    void end()
    {
        QProcess sleep;
        sleep.start("sleep", {"60"});
        QVERIFY(sleep.waitForStarted());
        Processes p;
        p.setActive(true);
        p.select(int(sleep.processId()));
        QCOMPARE(p.selected(), int(sleep.processId()));
        QSignalSpy ended(&p, &Processes::ended), failed(&p, &Processes::failed);

        // No free file descriptor: pidfd_open fails although the process runs.
        rlimit old;
        QCOMPARE(getrlimit(RLIMIT_NOFILE, &old), 0);
        rlimit none = old;
        none.rlim_cur = 0;
        QCOMPARE(setrlimit(RLIMIT_NOFILE, &none), 0);
        p.end(false);
        QCOMPARE(setrlimit(RLIMIT_NOFILE, &old), 0);
        QCOMPARE(ended.size(), 0);
        QCOMPARE(failed.size(), 1);
        QCOMPARE(sleep.state(), QProcess::Running);

        p.end(false);
        QTRY_COMPARE(ended.size(), 1);
        QCOMPARE(failed.size(), 1);
        QTRY_COMPARE(sleep.state(), QProcess::NotRunning);
        QCOMPARE(p.selected(), 0);
        p.end(false);   // nothing selected
        QCOMPARE(failed.size(), 1);
        QCOMPARE(ended.size(), 1);
    }
    void endedBeforeTheListKnew()
    {
        QProcess sleep;
        sleep.start("sleep", {"60"});
        QVERIFY(sleep.waitForStarted());
        Processes p;
        p.setActive(true);
        p.select(int(sleep.processId()));
        sleep.terminate();
        QVERIFY(sleep.waitForFinished());
        QSignalSpy ended(&p, &Processes::ended), failed(&p, &Processes::failed);
        p.end(false);
        QCOMPARE(ended.size(), 1);
        QCOMPARE(failed.size(), 0);
    }
};
QTEST_GUILESS_MAIN(TestProcesses)
#include "tst_processes.moc"
