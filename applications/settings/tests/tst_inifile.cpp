// Nuke Settings: the settings file writer. MIT.
#include "inifile.h"
#include <QFile>
#include <QFileInfo>
#include <QTemporaryDir>
#include <QTest>
#include <sys/stat.h>

class TestIniFile : public QObject
{
    Q_OBJECT
    static void put(const QString &path, const QByteArray &bytes)
    {
        QFile f(path);
        QVERIFY(f.open(QIODevice::WriteOnly));
        f.write(bytes);
    }
    static QByteArray get(const QString &path)
    {
        QFile f(path);
        return f.open(QIODevice::ReadOnly) ? f.readAll() : QByteArray("(no file)");
    }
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
    void files()
    {
        QTemporaryDir dir;
        const QString path = dir.filePath("new/dir/x.ini");
        QVERIFY(setKeys(path, "S", {{"a", "1"}}));
        QVERIFY(setKeys(path, "S", {{"a", "2"}}));
        QCOMPARE(get(path), QByteArray("[S]\na=2\n"));
    }
    void leavesLinksAlone()
    {
        QTemporaryDir dir;
        const QString real = dir.filePath("real"), link = dir.filePath("link.ini"), loose = dir.filePath("loose.ini");
        put(real, "export A=1\n");
        QVERIFY(QFile::link(real, link));
        QVERIFY(!setKeys(link, "S", {{"a", "2"}}));
        QCOMPARE(get(real), QByteArray("export A=1\n"));
        QVERIFY(QFileInfo(link).isSymLink());
        QVERIFY(QFile::link(dir.filePath("missing"), loose));
        QVERIFY(!setKeys(loose, "S", {{"a", "2"}}));
        QVERIFY(!QFile::exists(dir.filePath("missing")));
    }
    void onlySmallRegularFiles()
    {
        QTemporaryDir dir;
        const QString path = dir.filePath("x.ini"), pipe = dir.filePath("pipe.ini");
        const QByteArray text = "[S]\na=1\n" + QByteArray(100, '#') + "\n";
        put(path, text);
        QVERIFY(!setKeys(path, "S", {{"a", "2"}}, text.size() - 1));
        QCOMPARE(get(path), text);
        QVERIFY(setKeys(path, "S", {{"a", "2"}}, text.size()));
        QCOMPARE(mkfifo(qPrintable(pipe), 0600), 0);
        QVERIFY(!setKeys(pipe, "S", {{"a", "2"}}));   // opening it would wait for ever
        QVERIFY(!setKeys(dir.path(), "S", {{"a", "2"}}));
    }
};
QTEST_GUILESS_MAIN(TestIniFile)
#include "tst_inifile.moc"
