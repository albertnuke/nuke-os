// Nuke Screenshot: what is read from grim and how pictures are saved. MIT.
#include "capture.h"
#include "output.h"
#include <QElapsedTimer>
#include <QFileInfo>
#include <QSignalSpy>
#include <QTemporaryDir>
#include <QTest>
#include <sys/stat.h>

class TestCapture : public QObject
{
    Q_OBJECT
    QTemporaryDir m_home;
    Output run(const QString &script, qint64 maxBytes, int ms = 10000)
    {
        Output got;
        int calls = 0;
        readOutput(this, "sh", {"-c", script}, maxBytes, ms, [&](const Output &o) { got = o; ++calls; });
        if (!QTest::qWaitFor([&] { return calls > 0; }, 15000))
            qWarning("no answer");
        QTest::qWait(20);
        return calls == 1 ? got : Output();
    }
private slots:
    void initTestCase()
    {
        qputenv("HOME", m_home.path().toUtf8());
        qputenv("XDG_CONFIG_HOME", m_home.filePath("config").toUtf8());
    }
    void output()
    {
        Output o = run("printf 12345", 5);
        QVERIFY(o.ok);
        QCOMPARE(o.data, QByteArray("12345"));
        o = run("printf 123456", 5);
        QVERIFY(!o.ok && o.tooLarge && o.data.isEmpty());
        o = run("printf 1; echo first >&2; echo 'no output' >&2; exit 3", 5);
        QVERIFY(!o.ok && !o.tooLarge && o.data.isEmpty());
        QCOMPARE(o.error, QString("no output"));
    }
    void endless()
    {
        QElapsedTimer clock;
        clock.start();
        QVERIFY(run("exec cat /dev/zero", 1024 * 1024).tooLarge);
        QVERIFY(clock.elapsed() < 5000);   // stopped by its size, not by the time
        const Output o = run("exec sleep 60", 5, 200);
        QVERIFY(!o.ok && !o.tooLarge);
    }
    void notThere()
    {
        int calls = 0;
        readOutput(this, "nuke-no-such-program", {}, 5, 1000, [&](const Output &o) { calls += o.ok ? 100 : 1; });
        QTRY_COMPARE(calls, 1);
    }
    void savedForTheUserOnly()
    {
        const mode_t old = umask(0022);
        Capture c;
        QSignalSpy taken(&c, &Capture::taken);
        c.takeScreen(0);
        QVERIFY(taken.wait(5000));
        const bool saved = c.save();
        umask(old);
        QVERIFY2(saved, qPrintable(c.error()));
        QVERIFY(c.savedPath().startsWith(m_home.path()));
        struct stat st;
        QCOMPARE(stat(qPrintable(c.savedPath()), &st), 0);
        QCOMPARE(int(st.st_mode & 0777), 0600);
        QVERIFY(!QImage(c.savedPath()).isNull());
    }
};
QTEST_MAIN(TestCapture)
#include "tst_capture.moc"
