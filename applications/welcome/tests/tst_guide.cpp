// Nuke Welcome: the guide reader, on a small text and on the real guide. MIT.
#include "guide.h"
#include <QFile>
#include <QTest>

class TestGuide : public QObject
{
    Q_OBJECT
private slots:
    void sections()
    {
        const QVariantList s = readGuide(QStringLiteral(
            "# Title\nHello.\n\n## Keys\n\n| Keys | Action |\n|---|---|\n| Super+E | files |\n| Alt+F4 | close |\n\nAfter.\n\n## Empty\n\n## Text\n- one\n"));
        QCOMPARE(s.size(), 3);
        QCOMPARE(s.at(0).toMap().value("text").toString(), QStringLiteral("Hello."));
        const QVariantMap keys = s.at(1).toMap();
        QCOMPARE(keys.value("title").toString(), QStringLiteral("Keys"));
        QCOMPARE(keys.value("text").toString(), QStringLiteral("After."));
        QCOMPARE(keys.value("rows").toList().size(), 2);
        QCOMPARE(keys.value("rows").toList().at(0).toMap().value("keys").toString(), QStringLiteral("Super+E"));
        QCOMPARE(s.at(2).toMap().value("title").toString(), QStringLiteral("Text"));
    }
    void realGuide()
    {
        QFile f(QStringLiteral(GUIDE));
        QVERIFY(f.open(QIODevice::ReadOnly));
        const QVariantList s = readGuide(QString::fromUtf8(f.readAll()));
        QVERIFY(s.size() >= 4);
        int rows = 0;
        for (const QVariant &v : s) {
            const QVariantList r = v.toMap().value("rows").toList();
            rows += r.size();
            for (const QVariant &row : r) {
                QVERIFY(!row.toMap().value("keys").toString().isEmpty());
                QVERIFY(!row.toMap().value("action").toString().isEmpty());
            }
        }
        QVERIFY(rows >= 10);
    }
};
QTEST_GUILESS_MAIN(TestGuide)
#include "tst_guide.moc"
