// Nuke Settings: the settings file writer. MIT.
#include "inifile.h"
#include <QFile>
#include <QTemporaryDir>
#include <QTest>

class TestIniFile : public QObject
{
    Q_OBJECT
private slots:
    void changesOnlyTheKeys()
    {
        const QByteArray before = "# mine\n[Settings]\ngtk-font-name=Serif 12\ngtk-theme-name = Other\n\n[More]\ngtk-theme-name=keep\n";
        QCOMPARE(withKeys(before, "Settings", {{"gtk-theme-name", "Adwaita"}, {"new", "1"}}),
                 QByteArray("# mine\n[Settings]\ngtk-font-name=Serif 12\ngtk-theme-name=Adwaita\nnew=1\n\n[More]\ngtk-theme-name=keep\n"));
    }
    void addsTheGroup()
    {
        QCOMPARE(withKeys("", "Settings", {{"a", "1"}}), QByteArray("[Settings]\na=1\n"));
        QCOMPARE(withKeys("[X]\nb=2\n", "Settings", {{"a", "1"}}), QByteArray("[X]\nb=2\n\n[Settings]\na=1\n"));
    }
    void twiceIsTheSame()
    {
        const QByteArray once = withKeys("[X]\nb=2", "Settings", {{"a", "1"}});
        QCOMPARE(withKeys(once, "Settings", {{"a", "1"}}), once);
    }
    void followsLinks()
    {
        QTemporaryDir dir;
        const QString real = dir.filePath("real.ini"), link = dir.filePath("link.ini");
        QFile f(real);
        QVERIFY(f.open(QIODevice::WriteOnly));
        f.write("[S]\na=1\n");
        f.close();
        QVERIFY(QFile::link(real, link));
        QVERIFY(setKeys(link, "S", {{"a", "2"}}));
        QVERIFY(QFileInfo(link).isSymLink());
        QVERIFY(f.open(QIODevice::ReadOnly));
        QCOMPARE(f.readAll(), QByteArray("[S]\na=2\n"));
        QVERIFY(setKeys(dir.filePath("new/dir/x.ini"), "S", {{"a", "1"}}));
    }
};
QTEST_GUILESS_MAIN(TestIniFile)
#include "tst_inifile.moc"
