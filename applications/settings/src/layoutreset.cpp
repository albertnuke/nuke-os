// Nuke Settings: "Reset desktop layout". MIT.
#include "layoutreset.h"
#include <QDateTime>
#include <QDesktopServices>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QSaveFile>
#include <QStandardPaths>
#include <QUrl>
#include <algorithm>

namespace {
struct Item {
    const char *what;
    const char *source;   // below Paths::system
    const char *target;   // below Paths::config
};
const Item items[] = {
    {QT_TRANSLATE_NOOP("LayoutReset", "Dock and menu favourites"), "etc/skel/.config/lxqt/panel.conf", "lxqt/panel.conf"},
    {QT_TRANSLATE_NOOP("LayoutReset", "Files, desktop icons and wallpaper"), "etc/skel/.config/pcmanfm-qt/lxqt/settings.conf", "pcmanfm-qt/lxqt/settings.conf"},
    {QT_TRANSLATE_NOOP("LayoutReset", "Keyboard shortcuts and windows"), "usr/share/lxqt/wayland/labwc/rc.xml", "labwc/rc.xml"},
    {QT_TRANSLATE_NOOP("LayoutReset", "Right-click menu of the desktop"), "usr/share/lxqt/wayland/labwc/menu.xml", "labwc/menu.xml"},
};
constexpr QLatin1String filesSettings("pcmanfm-qt/lxqt/settings.conf");

bool readFile(const QString &path, QByteArray *data)
{
    QFile f(path);
    if (!QFileInfo(path).isFile() || !f.open(QIODevice::ReadOnly))
        return false;
    *data = f.readAll();
    return f.error() == QFileDevice::NoError;
}

// A new file beside the old one, then a rename: never half a file. QSaveFile
// keeps the permissions of a file that exists.
bool writeFile(const QString &path, const QByteArray &data)
{
    QSaveFile f(path);
    return f.open(QIODevice::WriteOnly) && f.write(data) == data.size() && f.commit();
}

// Makes the folder of `path`; `made` gets the folders that were not there, the
// deepest one first.
bool makeFolder(const QString &path, QStringList *made)
{
    const QString folder = QFileInfo(path).absolutePath();
    QStringList missing;
    for (QString d = folder; !QFileInfo::exists(d); d = QFileInfo(d).absolutePath())
        missing.append(d);
    *made = missing + *made;
    return QDir().mkpath(folder);
}
}

LayoutReset::LayoutReset(QObject *parent)
    : LayoutReset({qEnvironmentVariable("NUKE_SETTINGS_SYSTEM_ROOT", QStringLiteral("/")),
                   QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation),
                   QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation) + QStringLiteral("/nukeos/layout-backups")}, parent)
{
}

LayoutReset::LayoutReset(const Paths &paths, QObject *parent) : QObject(parent), m_paths(paths) {}

QString LayoutReset::shown(const QString &path)
{
    const QString home = QDir::homePath();
    return path.startsWith(home + QLatin1Char('/')) ? QLatin1Char('~') + path.mid(home.size()) : path;
}

QString LayoutReset::pendingFile() const
{
    return m_paths.backups + QStringLiteral("/at-next-login/") + filesSettings;
}

QVariantList LayoutReset::files() const
{
    QVariantList list;
    for (const Item &i : items)
        list.append(QVariantMap{{QStringLiteral("what"), tr(i.what)},
                                {QStringLiteral("path"), shown(QDir(m_paths.config).filePath(QLatin1String(i.target)))}});
    return list;
}

bool LayoutReset::isDefault() const
{
    for (const Item &i : items) {
        QByteArray fresh, mine;
        if (!readFile(QDir(m_paths.system).filePath(QLatin1String(i.source)), &fresh)
            || !readFile(QDir(m_paths.config).filePath(QLatin1String(i.target)), &mine) || fresh != mine)
            return false;
    }
    return true;
}

bool LayoutReset::fail(const QString &text)
{
    m_error = text;
    return false;
}

bool LayoutReset::reset()
{
    m_error.clear();
    m_backup.clear();
    const bool ok = run();
    Q_EMIT finished();
    return ok;
}

bool LayoutReset::run()
{
    struct Change {
        QString name, target;
        QByteArray fresh, old;
        bool existed;
    };
    QList<Change> changes;

    // 1. Read everything. Nothing is written until all of it is there.
    for (const Item &i : items) {
        const QString source = QDir(m_paths.system).filePath(QLatin1String(i.source));
        Change c{QLatin1String(i.target), QDir(m_paths.config).filePath(QLatin1String(i.target)), {}, {}, false};
        if (!readFile(source, &c.fresh) || c.fresh.isEmpty())
            return fail(tr("The default file %1 is missing or cannot be read.").arg(source));
        const QFileInfo info(c.target);
        if (info.isSymLink())
            return fail(tr("%1 is a link to a file kept elsewhere. Replace it yourself, or remove the link and try again.").arg(shown(c.target)));
        // Without a labwc folder the session copies all of labwc's files at the
        // next login. A folder with only these two would prevent that.
        if (c.name.startsWith(QLatin1String("labwc/")) && !info.dir().exists())
            continue;
        c.existed = info.exists();
        if (c.existed && !readFile(c.target, &c.old))
            return fail(tr("%1 cannot be read, so it cannot be backed up.").arg(shown(c.target)));
        changes.append(c);
    }

    // 2. Copy the old files to a new folder named after the time.
    QStringList madeForBackup;
    const auto undoBackup = [&] {
        if (!m_backup.isEmpty())
            QDir(m_backup).removeRecursively();   // made below, by this reset
        m_backup.clear();
        for (const QString &d : std::as_const(madeForBackup))
            QDir().rmdir(d);                      // only when empty
    };
    if (std::any_of(changes.cbegin(), changes.cend(), [](const Change &c) { return c.existed; })) {
        const QString stamp = QDateTime::currentDateTime().toString(QStringLiteral("yyyyMMdd-HHmmss"));
        const QDir root(m_paths.backups);
        makeFolder(root.filePath(stamp), &madeForBackup);
        for (int n = 1; n < 100 && m_backup.isEmpty(); ++n) {
            const QString name = n == 1 ? stamp : stamp + QLatin1Char('-') + QString::number(n);
            if (root.mkdir(name))                 // fails when it exists
                m_backup = root.filePath(name);
        }
        bool ok = !m_backup.isEmpty();
        for (const Change &c : std::as_const(changes)) {
            if (!ok || !c.existed)
                continue;
            const QString copy = QDir(m_backup).filePath(c.name);
            QByteArray check;
            ok = QDir().mkpath(QFileInfo(copy).absolutePath()) && QFile::copy(c.target, copy) && readFile(copy, &check) && check == c.old;
        }
        if (!ok) {
            undoBackup();
            return fail(tr("The backup could not be written to %1.").arg(shown(m_paths.backups)));
        }
    }

    // 3. Replace them. Files writes its settings again at log-out: a second copy
    // waits for the next login.
    for (const Change &c : std::as_const(changes)) {
        if (c.name == filesSettings) {
            Change later{c.name, pendingFile(), c.fresh, {}, false};
            later.existed = readFile(later.target, &later.old);
            changes.append(later);
            break;
        }
    }
    QStringList madeFolders;
    for (qsizetype n = 0; n < changes.size(); ++n) {
        if (makeFolder(changes.at(n).target, &madeFolders) && writeFile(changes.at(n).target, changes.at(n).fresh))
            continue;
        QStringList lost;
        for (qsizetype k = n - 1; k >= 0; --k) {
            const Change &c = changes.at(k);
            if (c.existed ? !writeFile(c.target, c.old) : !QFile::remove(c.target))
                lost.append(shown(c.target));
        }
        for (const QString &d : std::as_const(madeFolders))
            QDir().rmdir(d);
        const QString text = tr("%1 could not be written.").arg(shown(changes.at(n).target));
        if (!lost.isEmpty())
            return fail(text + QLatin1Char(' ') + tr("These files could not be put back: %1. Their old contents are in %2.").arg(lost.join(QStringLiteral(", ")), shown(m_backup)));
        undoBackup();
        return fail(text);
    }
    return true;
}

void LayoutReset::openBackup() const
{
    if (!m_backup.isEmpty())
        QDesktopServices::openUrl(QUrl::fromLocalFile(m_backup));
}
