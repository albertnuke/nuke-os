// Nuke Calendar: the limits of the events file. MIT.
#include "store.h"
#include <QFile>
#include <QSignalSpy>
#include <QTemporaryDir>
#include <QTest>

class TestStore : public QObject
{
    Q_OBJECT
    QTemporaryDir m_dir;
    QString write(const QString &name, const QByteArray &data)
    {
        QFile f(m_dir.filePath(name));
        return f.open(QIODevice::WriteOnly) && f.write(data) == data.size() ? f.fileName() : QString();
    }
    static QByteArray events(int n)
    {
        QByteArray out = "BEGIN:VCALENDAR\n";
        for (int i = 0; i < n; ++i)
            out += "BEGIN:VEVENT\nUID:" + QByteArray::number(i) + "\nDTSTART:20261210\nSUMMARY:s\nEND:VEVENT\n";
        return out + "END:VCALENDAR\n";
    }
    static QVariantMap fields(const QString &title)
    {
        return {{"title", title}, {"allDay", true}, {"startDate", "2026-12-10"}, {"endDate", "2026-12-10"}};
    }
private slots:
    void tooLargeFileIsLeftAlone()
    {
        const QByteArray data = events(50);
        const QString path = write("large.ics", data);
        Store s(path, 1000);
        QVERIFY(s.problem().contains("too large"));
        QCOMPARE(s.count(), 0);
        QVERIFY(!s.put(fields("new")).isEmpty());
        QFile f(path);
        QVERIFY(f.open(QIODevice::ReadOnly));
        QCOMPARE(f.readAll(), data);
        QCOMPARE(Store(path, data.size()).count(), 50);   // exactly at the limit
    }
    void neverWritesWhatItWouldNotRead()
    {
        Store s(m_dir.filePath("small.ics"), 600);
        QCOMPARE(s.put(fields("one")), QString());
        QVERIFY(!s.put(fields(QString(600, 'x'))).isEmpty());
        QCOMPARE(s.count(), 1);
        QCOMPARE(Store(m_dir.filePath("small.ics"), 600).problem(), QString());
        QVariantMap dense = fields("dense");
        dense["endDate"] = "2036-12-10";
        dense["repeat"] = "daily";
        QVERIFY(s.put(dense).contains("too long"));
    }
    void imports()
    {
        Store s(m_dir.filePath("mine.ics"), 8 * 1024 * 1024);
        QSignalSpy done(&s, &Store::done), failed(&s, &Store::failed);
        s.importFile(write("in.ics", events(20000)));
        QCOMPARE(s.count(), 20000);
        s.importFile(write("in.ics", events(20001)));   // the same again, and one more
        QCOMPARE(s.count(), 20001);
        QCOMPARE(done.size(), 2);
        s.importFile(write("big.ics", QByteArray(8 * 1024 * 1024 + 1, 'x')));
        QCOMPARE(failed.size(), 1);
        QVERIFY(failed.at(0).at(1).toString().contains("too large"));
        QCOMPARE(s.count(), 20001);
    }
};
QTEST_GUILESS_MAIN(TestStore)
#include "tst_store.moc"
