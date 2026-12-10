// Nuke Settings: "Reset desktop layout", in throw-away folders only. MIT.
#include "layoutreset.h"
#include <QDirIterator>
#include <QProcess>
#include <QRegularExpression>
#include <QTemporaryDir>
#include <QTest>
#include <unistd.h>

using Tree = QMap<QString, QByteArray>;   // file -> contents, folder/ -> nothing

class TestLayoutReset : public QObject
{
    Q_OBJECT
    std::unique_ptr<QTemporaryDir> m_dir;
    const QStringList m_targets{"labwc/menu.xml", "labwc/rc.xml", "lxqt/panel.conf", "pcmanfm-qt/lxqt/settings.conf"};

    QString at(const QString &name) const { return m_dir->filePath(name); }
    void put(const QString &name, const QByteArray &data) const
    {
        QVERIFY(QDir().mkpath(QFileInfo(at(name)).absolutePath()));
        QFile f(at(name));
        QVERIFY(f.open(QIODevice::WriteOnly) && f.write(data) == data.size());
    }
    QByteArray get(const QString &path) const
    {
        QFile f(QDir::isAbsolutePath(path) ? path : at(path));
        return f.open(QIODevice::ReadOnly) ? f.readAll() : QByteArray("<missing>");
    }
    Tree tree() const
    {
        Tree t;
        QDirIterator it(m_dir->path(), QDir::AllEntries | QDir::Hidden | QDir::System | QDir::NoDotAndDotDot, QDirIterator::Subdirectories);
        while (it.hasNext()) {
            const QFileInfo i = it.nextFileInfo();
            const QString name = QDir(m_dir->path()).relativeFilePath(i.filePath());
            if (i.isDir())
                t.insert(name + '/', {});
            else
                t.insert(name, get(i.filePath()));
        }
        return t;
    }
    LayoutReset::Paths paths() const { return {at("system"), at("home/.config"), at("home/.local/share/nukeos/layout-backups")}; }
    QByteArray fresh(const QString &target) const
    {
        return get((target.startsWith("labwc/") ? "system/usr/share/lxqt/wayland/" : "system/etc/skel/.config/") + target);
    }
private slots:
    void init()
    {
        m_dir = std::make_unique<QTemporaryDir>();
        for (const QString &t : m_targets) {
            put((t.startsWith("labwc/") ? "system/usr/share/lxqt/wayland/" : "system/etc/skel/.config/") + t, "new " + t.toUtf8() + '\n');
            put("home/.config/" + t, QByteArray("old\0\xff\r\n", 7) + t.toUtf8());   // not only text
        }
        put("home/.config/labwc/environment", "XKB_DEFAULT_LAYOUT=ca\n");
        put("home/.config/lxqt/session.conf", "[General]\n");
    }
    void backsUpThenCopies()
    {
        const Tree before = tree();
        LayoutReset r(paths());
        QVERIFY(!r.isDefault());
        QVERIFY2(r.reset(), qPrintable(r.error()));
        QVERIFY(r.error().isEmpty());
        QVERIFY(r.isDefault());
        QVERIFY(QRegularExpression("/layout-backups/\\d{8}-\\d{6}$").match(r.backup()).hasMatch());
        for (const QString &t : m_targets) {
            QCOMPARE(get(r.backup() + '/' + t), before.value("home/.config/" + t));
            QCOMPARE(get("home/.config/" + t), fresh(t));
        }
        QCOMPARE(get(r.pendingFile()), fresh("pcmanfm-qt/lxqt/settings.conf"));
        // Nothing else was changed, added or removed.
        const Tree after = tree();
        for (auto it = before.cbegin(); it != before.cend(); ++it)
            if (!m_targets.contains(QString(it.key()).remove("home/.config/")))
                QCOMPARE(after.value(it.key(), "gone"), it.value());
        int backed = 0;
        for (auto it = after.cbegin(); it != after.cend(); ++it) {
            if (before.contains(it.key()))
                continue;
            QVERIFY2(it.key().startsWith("home/.local/"), qPrintable(it.key()));
            backed += !it.key().endsWith('/');
        }
        QCOMPARE(backed, 5);   // four old files and the copy for the next login
    }
    void secondRunMakesASecondBackup()
    {
        LayoutReset r(paths());
        QVERIFY(r.reset());
        const QString first = r.backup();
        const QByteArray old = get(first + "/lxqt/panel.conf");
        QVERIFY(r.reset());
        QVERIFY(r.backup() != first);
        QCOMPARE(get(first + "/lxqt/panel.conf"), old);
        QCOMPARE(get(r.backup() + "/lxqt/panel.conf"), fresh("lxqt/panel.conf"));
        QVERIFY(r.isDefault());
    }
    void missingUserFile()
    {
        QVERIFY(QFile::remove(at("home/.config/lxqt/panel.conf")));
        LayoutReset r(paths());
        QVERIFY(r.reset());
        QCOMPARE(get("home/.config/lxqt/panel.conf"), fresh("lxqt/panel.conf"));
        QVERIFY(!QFile::exists(r.backup() + "/lxqt/panel.conf"));
        QVERIFY(QFile::exists(r.backup() + "/labwc/rc.xml"));
    }
    void nothingToBackUp()
    {
        QVERIFY(QDir(at("home")).removeRecursively());
        LayoutReset r(paths());
        QVERIFY2(r.reset(), qPrintable(r.error()));
        QVERIFY(r.backup().isEmpty());
        QCOMPARE(get("home/.config/lxqt/panel.conf"), fresh("lxqt/panel.conf"));
        // The session fills this folder at the next login, if it is not there.
        QVERIFY(!QFile::exists(at("home/.config/labwc")));
    }
    void missingSource_data()
    {
        QTest::addColumn<QString>("source");
        QTest::newRow("first") << "system/etc/skel/.config/lxqt/panel.conf";
        QTest::newRow("last") << "system/usr/share/lxqt/wayland/labwc/menu.xml";
    }
    void missingSource()
    {
        QFETCH(QString, source);
        QVERIFY(QFile::remove(at(source)));
        const Tree before = tree();
        LayoutReset r(paths());
        QVERIFY(!r.reset());
        QVERIFY(r.error().contains(QFileInfo(source).fileName()));
        QCOMPARE(tree(), before);
    }
    void unwritable_data()
    {
        QTest::addColumn<QString>("folder");
        QTest::newRow("first target") << "home/.config/lxqt";
        QTest::newRow("after others were replaced") << "home/.config/labwc";
        QTest::newRow("backup") << "home/.local/share";
    }
    void unwritable()
    {
        if (geteuid() == 0)
            QSKIP("root can write everywhere");
        QFETCH(QString, folder);
        QVERIFY(QDir().mkpath(at(folder)));
        const Tree before = tree();
        QVERIFY(QFile::setPermissions(at(folder), QFile::ReadOwner | QFile::ExeOwner));
        LayoutReset r(paths());
        const bool ok = r.reset();
        QFile::setPermissions(at(folder), QFile::ReadOwner | QFile::WriteOwner | QFile::ExeOwner);
        QVERIFY(!ok);
        QVERIFY(!r.error().isEmpty());
        QVERIFY(r.backup().isEmpty());
        QCOMPARE(tree(), before);   // also no new folder: Files reads an empty one as "no settings"
    }
    void linkIsLeftAlone()
    {
        put("dotfiles/rc.xml", "mine");
        QVERIFY(QFile::remove(at("home/.config/labwc/rc.xml")));
        QVERIFY(QFile::link(at("dotfiles/rc.xml"), at("home/.config/labwc/rc.xml")));
        const Tree before = tree();
        LayoutReset r(paths());
        QVERIFY(!r.reset());
        QCOMPARE(tree(), before);
        QVERIFY(QFileInfo(at("home/.config/labwc/rc.xml")).isSymLink());
    }
    void finishedAtTheNextLogin()
    {
        const auto login = [this] {
            QProcess p;
            QProcessEnvironment e = QProcessEnvironment::systemEnvironment();
            e.insert("HOME", at("home"));
            e.insert("XDG_CONFIG_HOME", at("home/.config"));
            e.insert("XDG_DATA_HOME", at("home/.local/share"));
            p.setProcessEnvironment(e);
            p.start(FINISH_SCRIPT, QStringList());
            return p.waitForFinished() && p.exitStatus() == QProcess::NormalExit && p.exitCode() == 0;
        };
        const QString files = "pcmanfm-qt/lxqt/settings.conf";
        const Tree before = tree();
        QVERIFY(login());
        QCOMPARE(tree(), before);                       // no reset: nothing to do
        LayoutReset r(paths());
        QVERIFY(r.reset());
        put("home/.config/" + files, "old again");      // Files at log-out
        QVERIFY(login());
        QCOMPARE(get("home/.config/" + files), fresh(files));
        QVERIFY(!QFile::exists(r.pendingFile()));
        put("home/.config/" + files, "my later change");
        QVERIFY(login());
        QCOMPARE(get("home/.config/" + files), QByteArray("my later change"));
    }
};
QTEST_GUILESS_MAIN(TestLayoutReset)
#include "tst_layoutreset.moc"
