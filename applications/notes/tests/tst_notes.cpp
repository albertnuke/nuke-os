// Nuke Notes: nothing that was written gets lost. MIT.
#include "notes.h"
#include <QAbstractItemModelTester>
#include <QDir>
#include <QFile>
#include <QSignalSpy>
#include <QTemporaryDir>
#include <QTest>

class TestNotes : public QObject
{
    Q_OBJECT
    QTemporaryDir m_home;
    QString m_dir;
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
    QStringList files() const { return QDir(m_dir).entryList(QDir::Files); }
private Q_SLOTS:
    void init()
    {
        qputenv("XDG_DATA_HOME", m_home.path().toUtf8());
        m_dir = m_home.path() + "/nukeos/notes";
        QDir(m_dir).removeRecursively();
    }
    void typing()
    {
        NoteStore s;
        QAbstractItemModelTester check(&s);
        const QString a = s.create();
        QVERIFY(files().isEmpty());   // nothing typed, no file
        s.setText(a, "Milk\nand bread");
        QTRY_COMPARE(files(), QStringList{a});
        QCOMPARE(get(m_dir + "/" + a), QByteArray("Milk\nand bread"));
        QCOMPARE(QFile::permissions(m_dir + "/" + a) & (QFile::ReadGroup | QFile::ReadOther), QFile::Permissions());
        const QString b = s.create();
        QVERIFY(a != b);
        s.setText(b, "Second");
        QCOMPARE(s.nameAt(0), b);
        QTest::qWait(5);
        s.setText(a, "Milk\nand butter");
        QCOMPARE(s.nameAt(0), a);    // the last change comes first
        s.leave(s.create());         // an empty note goes away
        QCOMPARE(s.total(), 2);
    }
    void closing()
    {
        { NoteStore s; s.setText(s.create(), QString::fromUtf8("Übung ☕")); }
        NoteStore again;
        QCOMPARE(again.total(), 1);
        QCOMPARE(again.text(again.nameAt(0)), QString::fromUtf8("Übung ☕"));
    }
    void searching()
    {
        NoteStore s;
        QAbstractItemModelTester check(&s);
        s.setText(s.create(), "Soup\nonions\nred Lentils");
        s.setText(s.create(), "Books");
        s.setSearch("lentils soup");
        QCOMPARE(s.count(), 1);
        QCOMPARE(s.data(s.index(0), NoteStore::PreviewRole).toString(), QStringLiteral("red Lentils"));
        s.setText(s.create(), "Walk\nTake the valley path along the river instead");
        s.setSearch("river");
        QCOMPARE(s.data(s.index(0), NoteStore::PreviewRole).toString(), QString::fromUtf8("…along the river instead"));
        s.setSearch("nothing like it");
        QCOMPARE(s.count(), 0);
        s.setSearch("");
        QCOMPARE(s.count(), 3);
    }
    void trash()
    {
        NoteStore s;
        const QString a = s.create();
        s.setText(a, "Keep me");
        QVERIFY(s.remove(a));
        QVERIFY(files().isEmpty());
        QCOMPARE(get(m_home.path() + "/Trash/files/" + a), QByteArray("Keep me"));
        QCOMPARE(s.restore(), a);
        QCOMPARE(s.text(a), QStringLiteral("Keep me"));
        QVERIFY(QDir(m_home.path() + "/Trash/info").entryList(QDir::Files).isEmpty());
        QVERIFY(!s.canRestore());
    }
    void otherPrograms()
    {
        NoteStore s;
        const QString a = s.create();
        s.setText(a, "one");
        s.save();
        QSignalSpy replaced(&s, &NoteStore::replaced);
        put(m_dir + "/" + a, "two");
        s.refresh();
        QCOMPARE(replaced.count(), 1);
        QCOMPARE(s.text(a), QStringLiteral("two"));
        // Changed on both sides: both stay.
        QSignalSpy renamed(&s, &NoteStore::renamed);
        s.setText(a, "mine");
        put(m_dir + "/" + a, "theirs");
        s.save();
        QCOMPARE(renamed.count(), 1);
        QCOMPARE(get(m_dir + "/" + a), QByteArray("theirs"));
        QCOMPARE(get(m_dir + "/" + renamed.at(0).at(1).toString()), QByteArray("mine"));
        s.refresh();
        QCOMPARE(s.total(), 2);
    }
    void notText()
    {
        QDir().mkpath(m_dir);
        put(m_dir + "/latin1.txt", "caf\xe9");
        put(m_dir + "/windows.txt", "a\r\nb");
        NoteStore s;
        QCOMPARE(s.total(), 1);
        s.leave("windows.txt");
        s.save();
        QCOMPARE(get(m_dir + "/windows.txt"), QByteArray("a\r\nb"));
        QCOMPARE(get(m_dir + "/latin1.txt"), QByteArray("caf\xe9"));
    }
    void links()
    {
        const QString secret = m_home.filePath("secret");
        put(secret, "key");
        QVERIFY(QDir().mkpath(m_dir));
        QVERIFY(QFile::link(secret, m_dir + "/link.txt"));
        NoteStore s;
        QVERIFY(!s.has("link.txt"));
        // A note whose file becomes a link with the same text, or a loose one.
        for (const QString &target : {secret, m_home.filePath("missing")}) {
            const QString a = s.create();
            s.setText(a, "key");
            s.save();
            QVERIFY(QFile::remove(m_dir + "/" + a));
            QVERIFY(QFile::link(target, m_dir + "/" + a));
            QSignalSpy renamed(&s, &NoteStore::renamed);
            s.setText(a, "key, changed");
            s.save();
            QCOMPARE(renamed.size(), 1);
            QCOMPARE(get(m_dir + "/" + renamed.at(0).at(1).toString()), QByteArray("key, changed"));
            QCOMPARE(get(secret), QByteArray("key"));
            QVERIFY(!QFile::exists(m_home.filePath("missing")));
            QVERIFY(QFileInfo(m_dir + "/" + a).isSymLink());
        }
    }
    void fullDisk()
    {
        NoteStore s;
        const QString a = s.create();
        s.setText(a, "text");
        QFile::setPermissions(m_dir, QFile::ReadOwner | QFile::ExeOwner);
        s.save();
        QVERIFY(!s.error().isEmpty());
        QCOMPARE(s.text(a), QStringLiteral("text"));
        s.refresh();
        QVERIFY(s.has(a));
        QFile::setPermissions(m_dir, QFile::ReadOwner | QFile::WriteOwner | QFile::ExeOwner);
        s.save();
        QVERIFY(s.error().isEmpty());
        QCOMPARE(get(m_dir + "/" + a), QByteArray("text"));
    }
};
QTEST_GUILESS_MAIN(TestNotes)
#include "tst_notes.moc"
