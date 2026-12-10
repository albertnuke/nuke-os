// Nuke Notes: the notes, one text file each. MIT.
#include "notes.h"
#include <QCoreApplication>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QLocale>
#include <QSaveFile>
#include <QSet>
#include <QStandardPaths>
#include <QStringDecoder>
#include <algorithm>

static const qint64 largest = 1024 * 1024;   // a larger file is no note

NoteStore::NoteStore(QObject *parent)
    : QAbstractListModel(parent),
      m_folder(QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation) + QStringLiteral("/nukeos/notes"))
{
    if (QDir().mkpath(m_folder))
        QFile::setPermissions(m_folder, QFile::ReadOwner | QFile::WriteOwner | QFile::ExeOwner);
    m_save.setSingleShot(true);
    m_save.setInterval(600);
    connect(&m_save, &QTimer::timeout, this, &NoteStore::save);
    m_read.setSingleShot(true);
    m_read.setInterval(200);
    connect(&m_read, &QTimer::timeout, this, &NoteStore::refresh);
    connect(&m_watcher, &QFileSystemWatcher::directoryChanged, &m_read, qOverload<>(&QTimer::start));
    m_watcher.addPath(m_folder);
    connect(qApp, &QCoreApplication::aboutToQuit, this, &NoteStore::save);
    refresh();
}

NoteStore::~NoteStore() { save(); }

int NoteStore::rowCount(const QModelIndex &parent) const { return parent.isValid() ? 0 : count(); }

QHash<int, QByteArray> NoteStore::roleNames() const
{
    return {{NameRole, "name"}, {TitleRole, "title"}, {PreviewRole, "preview"}, {WhenRole, "when"}};
}

int NoteStore::find(const QString &name) const
{
    for (int i = 0; i < m_notes.size(); ++i) {
        if (m_notes.at(i).name == name)
            return i;
    }
    return -1;
}

static QStringList lines(const QString &text)
{
    QStringList out;
    const QStringList all = text.split(QLatin1Char('\n'));
    for (const QString &line : all) {
        if (!line.trimmed().isEmpty())
            out.append(line.trimmed());
    }
    return out;
}

static QStringList words(const QString &search) { return search.simplified().split(QLatin1Char(' '), Qt::SkipEmptyParts); }

QString NoteStore::text(const QString &name) const
{
    const int i = find(name);
    return i < 0 ? QString() : m_notes.at(i).text;
}

QString NoteStore::title(const QString &name) const { return lines(text(name)).value(0, tr("New note")); }

QString NoteStore::changedText(const QString &name) const
{
    const int i = find(name);
    if (i < 0)
        return {};
    const QDateTime t = m_notes.at(i).changed;
    const qint64 days = t.date().daysTo(QDate::currentDate());
    const QString time = QLocale().timeFormat(QLocale::ShortFormat).contains(QLatin1Char('a'), Qt::CaseInsensitive)
        ? QLocale().toString(t.time(), QStringLiteral("h:mm AP")) : t.time().toString(QStringLiteral("HH:mm"));
    if (days == 0)
        return tr("Today, %1").arg(time);
    if (days == 1)
        return tr("Yesterday, %1").arg(time);
    return QLocale().toString(t.date(), t.date().year() == QDate::currentDate().year() ? QStringLiteral("d MMMM") : QStringLiteral("d MMMM yyyy"));
}

QVariant NoteStore::data(const QModelIndex &index, int role) const
{
    const QString name = m_rows.value(index.row());
    switch (role) {
    case NameRole: return name;
    case TitleRole: case Qt::DisplayRole: return title(name);
    case WhenRole: return changedText(name);
    case PreviewRole: {
        const QStringList all = lines(text(name)), w = words(m_search);
        // While searching, the line that was found.
        for (int i = 1; i < all.size() && !w.isEmpty(); ++i) {
            const qsizetype at = all.at(i).indexOf(w.constFirst(), 0, Qt::CaseInsensitive);
            if (at >= 0) {
                const qsizetype from = at < 20 ? 0 : all.at(i).lastIndexOf(QLatin1Char(' '), at - 10) + 1;
                return from > 0 ? QStringLiteral("…") + all.at(i).mid(from) : all.at(i);
            }
        }
        return all.mid(1, 3).join(QLatin1Char(' '));
    }
    default: return {};
    }
}

void NoteStore::setSearch(const QString &search)
{
    if (m_search == search)
        return;
    m_search = search;
    Q_EMIT searchChanged();
    arrange();
}

// Brings the rows in order with single steps, so that the list can move them.
void NoteStore::arrange()
{
    std::stable_sort(m_notes.begin(), m_notes.end(), [](const Note &a, const Note &b) { return a.changed > b.changed; });
    const QStringList w = words(m_search);
    QStringList rows;
    for (const Note &n : std::as_const(m_notes)) {
        if (std::all_of(w.cbegin(), w.cend(), [&n](const QString &word) { return n.text.contains(word, Qt::CaseInsensitive); }))
            rows.append(n.name);
    }
    const QSet<QString> keep(rows.cbegin(), rows.cend());
    for (int i = count() - 1; i >= 0; --i) {
        if (!keep.contains(m_rows.at(i))) {
            beginRemoveRows({}, i, i);
            m_rows.removeAt(i);
            endRemoveRows();
        }
    }
    for (int i = 0; i < rows.size(); ++i) {
        if (m_rows.value(i) == rows.at(i))
            continue;
        const int from = rowOf(rows.at(i));
        if (from < 0) {
            beginInsertRows({}, i, i);
            m_rows.insert(i, rows.at(i));
            endInsertRows();
        } else {
            beginMoveRows({}, from, from, {}, i);
            m_rows.move(from, i);
            endMoveRows();
        }
    }
    if (!m_rows.isEmpty())
        Q_EMIT dataChanged(index(0), index(count() - 1));
    Q_EMIT changed();
}

QString NoteStore::freeName() const
{
    const QString base = QDateTime::currentDateTime().toString(QStringLiteral("yyyy-MM-dd-HHmmss"));
    QString name = base + QStringLiteral(".txt");
    for (int i = 2; has(name) || QFileInfo::exists(path(name)) || QFileInfo(path(name)).isSymLink(); ++i)
        name = QStringLiteral("%1-%2.txt").arg(base).arg(i);
    return name;
}

QString NoteStore::create()
{
    Note n;
    n.name = freeName();
    n.changed = QDateTime::currentDateTime();
    m_notes.prepend(n);
    setSearch(QString());
    arrange();
    return n.name;
}

void NoteStore::setText(const QString &name, const QString &text)
{
    const int i = find(name);
    if (i < 0 || m_notes.at(i).text == text)
        return;
    Note &n = m_notes[i];
    n.text = text;
    n.dirty = true;
    n.changed = QDateTime::currentDateTime();
    m_save.start();
    arrange();
}

// A link could lead to any file: it is no note, and is neither read nor written.
static bool isLink(const QString &path) { return QFileInfo(path).isSymLink(); }

static bool read(const QString &path, QByteArray *out)
{
    if (isLink(path))
        return false;
    QFile f(path);
    if (!f.open(QIODevice::ReadOnly))
        return false;
    *out = f.read(largest + 1);
    return f.error() == QFile::NoError;
}

bool NoteStore::write(Note &note)
{
    QByteArray now;
    const bool there = QFileInfo::exists(path(note.name)) || isLink(path(note.name));
    if (there && (!read(path(note.name), &now) || !note.onDisk || now != note.disk)) {
        // Another program wrote it: leave that file, keep this text as a new note.
        const QString old = note.name;
        note.name = freeName();
        note.onDisk = false;
        const int row = rowOf(old);
        if (row >= 0)
            m_rows[row] = note.name;
        Q_EMIT renamed(old, note.name);
        m_read.start();
    }
    const QByteArray out = note.text.toUtf8();
    QSaveFile f(path(note.name));
    f.setDirectWriteFallback(false);
    if (!QDir().mkpath(m_folder) || !f.open(QIODevice::WriteOnly) || !f.setPermissions(QFile::ReadOwner | QFile::WriteOwner)
        || f.write(out) != out.size() || !f.commit()) {
        setError(f.errorString());
        return false;
    }
    note.disk = out;
    note.onDisk = true;
    note.dirty = false;
    return true;
}

void NoteStore::save()
{
    m_save.stop();
    bool ok = true;
    for (Note &n : m_notes) {
        if (n.dirty && (n.onDisk || !n.text.trimmed().isEmpty()))
            ok = write(n) && ok;
    }
    if (ok)
        setError(QString());
    else
        m_save.start(5000);   // again, until there is room
}

void NoteStore::leave(const QString &name)
{
    save();
    const int i = find(name);
    if (i < 0 || !m_notes.at(i).text.trimmed().isEmpty() || (m_notes.at(i).onDisk && m_notes.at(i).dirty))
        return;
    QByteArray now;
    if (m_notes.at(i).onDisk && read(path(name), &now) && now == m_notes.at(i).disk)
        QFile::remove(path(name));
    m_notes.removeAt(i);
    arrange();
}

bool NoteStore::remove(const QString &name)
{
    save();
    const int i = find(name);
    if (i < 0)
        return false;
    if (m_notes.at(i).onDisk && QFileInfo::exists(path(name))) {
        QString to;
        if (!QFile::moveToTrash(path(name), &to)) {
            setError(tr("The note could not be moved to the trash."));
            return false;
        }
        m_trashed = to;
        m_trashedName = name;
    }
    m_notes.removeAt(i);
    arrange();
    return true;
}

QString NoteStore::restore()
{
    if (m_trashed.isEmpty())
        return {};
    const QString name = QFileInfo::exists(path(m_trashedName)) || isLink(path(m_trashedName)) ? freeName() : m_trashedName;
    const bool ok = QFile::rename(m_trashed, path(name));
    if (ok) {   // .../Trash/files/x and .../Trash/info/x.trashinfo
        const QFileInfo f(m_trashed);
        QFile::remove(f.dir().filePath(QStringLiteral("../info/") + f.fileName() + QStringLiteral(".trashinfo")));
    }
    m_trashed.clear();
    refresh();
    return ok ? name : QString();
}

void NoteStore::refresh()
{
    const QFileInfoList files = QDir(m_folder).entryInfoList({QStringLiteral("*.txt")}, QDir::Files | QDir::Readable | QDir::NoSymLinks);
    QSet<QString> seen;
    for (const QFileInfo &f : files) {
        QByteArray bytes;
        if (f.size() > largest || !read(f.filePath(), &bytes))
            continue;
        QStringDecoder utf8(QStringDecoder::Utf8, QStringDecoder::Flag::Stateless);
        QString text = utf8(bytes);
        // Not text that could be written back the same: not shown, so not touched.
        if (utf8.hasError() || text.contains(QChar(0)))
            continue;
        seen.insert(f.fileName());
        text.replace(QStringLiteral("\r\n"), QStringLiteral("\n"));
        int i = find(f.fileName());
        if (i < 0) {
            Note n;
            n.name = f.fileName();
            m_notes.append(n);
            i = int(m_notes.size()) - 1;
        } else if (m_notes.at(i).dirty || (m_notes.at(i).onDisk && m_notes.at(i).disk == bytes)) {
            continue;   // unsaved text: write() sorts it out
        }
        Note &n = m_notes[i];
        n.text = text;
        n.disk = bytes;
        n.onDisk = true;
        n.changed = f.lastModified();
        Q_EMIT replaced(n.name);
    }
    for (int i = int(m_notes.size()) - 1; i >= 0; --i) {
        if (m_notes.at(i).onDisk && !m_notes.at(i).dirty && !seen.contains(m_notes.at(i).name))
            m_notes.removeAt(i);
    }
    arrange();
}

void NoteStore::setError(const QString &error)
{
    if (m_error == error)
        return;
    m_error = error;
    Q_EMIT errorChanged();
}
