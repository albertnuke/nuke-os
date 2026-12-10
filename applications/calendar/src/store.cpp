// Nuke Calendar: the events file, and what the views ask of it. MIT.
#include "store.h"
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QHash>
#include <QSaveFile>
#include <QStandardPaths>
#include <QTimeZone>
#include <QUuid>

static QString text(QDate d) { return d.toString(Qt::ISODate); }
static QDate date(const QVariant &v) { return QDate::fromString(v.toString(), Qt::ISODate); }

Store::Store(QObject *parent)
    : Store(QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation) + QStringLiteral("/nukeos/calendar.ics"), Ics::MAX_BYTES, parent)
{
}

Store::Store(const QString &path, qint64 maxBytes, QObject *parent) : QObject(parent), m_path(path), m_maxBytes(maxBytes)
{
    QDir().mkpath(QFileInfo(m_path).absolutePath());
    load();
    // Another window, or the user, may change the file.
    m_watcher.addPath(QFileInfo(m_path).absolutePath());
    m_reload.setSingleShot(true);
    m_reload.setInterval(200);
    connect(&m_watcher, &QFileSystemWatcher::directoryChanged, this, [this] { m_reload.start(); });
    connect(&m_reload, &QTimer::timeout, this, &Store::load);
}

void Store::load()
{
    QFile f(m_path);
    QByteArray now;
    QString problem;
    if (f.exists()) {
        if (f.open(QIODevice::ReadOnly))
            now = f.read(m_maxBytes + 1);
        else
            problem = tr("%1 cannot be read: %2").arg(m_path, f.errorString());
        if (now.size() > m_maxBytes) {
            problem = tr("%1 is too large for a calendar. It is not read, and nothing is saved to it.").arg(m_path);
            now.clear();
        }
    }
    if (m_revision > 0 && now == m_onDisk && problem == m_problem)
        return;
    const Ics::Result r = Ics::read(now);
    // What cannot be read in full must not be written over.
    if (problem.isEmpty() && !now.trimmed().isEmpty() && (!r.valid || r.tooMany || r.skipped > 0 || r.simplified > 0))
        problem = tr("%1 holds something Nuke Calendar did not write. Your events are shown, but changes are not saved, so that nothing in the file is lost.").arg(m_path);
    m_problem = problem;
    m_onDisk = now;
    m_events = r.events;
    ++m_revision;
    Q_EMIT changed();
}

bool Store::save(const QList<Event> &events)
{
    load();
    if (!m_problem.isEmpty()) {
        Q_EMIT failed(tr("Not saved"), m_problem);
        return false;
    }
    const QByteArray out = Ics::write(events);
    if (out.size() > m_maxBytes || events.size() > Ics::MAX_EVENTS) {   // load() would refuse it
        Q_EMIT failed(tr("Not saved"), tr("The calendar is full."));
        return false;
    }
    QSaveFile f(m_path);
    f.setDirectWriteFallback(false);
    const bool ok = QDir().mkpath(QFileInfo(m_path).absolutePath()) && f.open(QIODevice::WriteOnly)
        && f.setPermissions(QFile::ReadOwner | QFile::WriteOwner) && f.write(out) == out.size() && f.commit();
    if (!ok) {
        Q_EMIT failed(tr("Not saved"), f.errorString());
        return false;
    }
    m_onDisk = out;
    m_events = events;
    ++m_revision;
    Q_EMIT changed();
    return true;
}

QVariantMap Store::days(const QString &from, const QString &to) const
{
    const QDate first = date(from), last = date(to);
    QMap<QDate, QList<QVariantMap>> found;
    for (const Event &e : m_events) {
        const QList<QDateTime> starts = e.starts(first, last);
        for (const QDateTime &s : starts) {
            const QDateTime end = s.addSecs(e.start.secsTo(e.end));
            for (QDate d = qMax(first, s.date()); d <= last; d = d.addDays(1)) {
                const QDateTime dayStart(d, QTime(0, 0), QTimeZone::UTC), dayEnd = dayStart.addDays(1);
                if (end < dayStart || (end == dayStart && end > s))
                    break;
                const bool starts = s >= dayStart, ends = end <= dayEnd;
                found[d].append({{QStringLiteral("uid"), e.uid}, {QStringLiteral("title"), e.title.isEmpty() ? tr("Untitled") : e.title},
                                 {QStringLiteral("location"), e.location}, {QStringLiteral("color"), e.color},
                                 // A whole day in the middle of a long event looks like an all-day one.
                                 {QStringLiteral("allDay"), e.allDay || (!starts && !ends)},
                                 {QStringLiteral("start"), s.time().toString(QStringLiteral("HH:mm"))},
                                 {QStringLiteral("end"), end.time().toString(QStringLiteral("HH:mm"))},
                                 {QStringLiteral("from"), starts ? int(dayStart.secsTo(s) / 60) : 0},
                                 {QStringLiteral("to"), ends ? int(dayStart.secsTo(end) / 60) : 1440},
                                 {QStringLiteral("starts"), starts}, {QStringLiteral("ends"), ends},
                                 {QStringLiteral("repeats"), !e.repeat.isEmpty()}});
            }
        }
    }
    QVariantMap out;
    for (auto it = found.begin(); it != found.end(); ++it) {
        std::stable_sort(it->begin(), it->end(), [](const QVariantMap &a, const QVariantMap &b) {
            const bool x = a.value(QStringLiteral("allDay")).toBool(), y = b.value(QStringLiteral("allDay")).toBool();
            return x != y ? x : a.value(QStringLiteral("from")).toInt() < b.value(QStringLiteral("from")).toInt();
        });
        QVariantList list;
        for (const QVariantMap &m : std::as_const(*it))
            list.append(m);
        out.insert(text(it.key()), list);
    }
    return out;
}

QVariantList Store::columns(const QVariantList &day) const
{
    // Events that overlap, directly or through others, share the width.
    QList<QVariantMap> timed;
    for (const QVariant &v : day) {
        if (!v.toMap().value(QStringLiteral("allDay")).toBool())
            timed.append(v.toMap());
    }
    const auto from = [](const QVariantMap &m) { return m.value(QStringLiteral("from")).toInt(); };
    // A short event is drawn half an hour high.
    const auto to = [&](const QVariantMap &m) { return qMax(m.value(QStringLiteral("to")).toInt(), from(m) + 30); };
    QVariantList out;
    for (qsizetype i = 0; i < timed.size();) {
        QList<int> columnEnds;
        qsizetype j = i;
        int groupEnd = to(timed.at(i));
        for (; j < timed.size() && (j == i || from(timed.at(j)) < groupEnd); ++j) {
            int c = 0;
            while (c < columnEnds.size() && columnEnds.at(c) > from(timed.at(j)))
                ++c;
            if (c == columnEnds.size())
                columnEnds.append(0);
            columnEnds[c] = to(timed.at(j));
            timed[j].insert(QStringLiteral("column"), c);
            groupEnd = qMax(groupEnd, to(timed.at(j)));
        }
        for (; i < j; ++i) {
            timed[i].insert(QStringLiteral("columns"), int(columnEnds.size()));
            out.append(timed.at(i));
        }
    }
    return out;
}

QVariantMap Store::event(const QString &uid) const
{
    for (const Event &e : m_events) {
        if (e.uid == uid)
            return {{QStringLiteral("uid"), e.uid}, {QStringLiteral("title"), e.title}, {QStringLiteral("location"), e.location},
                    {QStringLiteral("notes"), e.notes}, {QStringLiteral("color"), e.color}, {QStringLiteral("allDay"), e.allDay},
                    {QStringLiteral("startDate"), text(e.start.date())}, {QStringLiteral("startTime"), e.start.time().toString(QStringLiteral("HH:mm"))},
                    {QStringLiteral("endDate"), text(e.allDay ? e.end.date().addDays(-1) : e.end.date())},
                    {QStringLiteral("endTime"), e.end.time().toString(QStringLiteral("HH:mm"))},
                    {QStringLiteral("repeat"), e.repeat}, {QStringLiteral("until"), e.until.isValid() ? text(e.until) : QString()}};
    }
    return {};
}

QString Store::put(const QVariantMap &f)
{
    Event e;
    e.uid = f.value(QStringLiteral("uid")).toString();
    e.title = f.value(QStringLiteral("title")).toString().simplified();
    e.location = f.value(QStringLiteral("location")).toString().simplified();
    e.notes = f.value(QStringLiteral("notes")).toString().trimmed();
    e.color = f.value(QStringLiteral("color")).toString();
    e.allDay = f.value(QStringLiteral("allDay")).toBool();
    e.repeat = f.value(QStringLiteral("repeat")).toString();
    e.until = e.repeat.isEmpty() ? QDate() : date(f.value(QStringLiteral("until")));
    const QDate first = date(f.value(QStringLiteral("startDate"))), last = date(f.value(QStringLiteral("endDate")));
    if (e.title.isEmpty())
        return tr("Give the event a name.");
    if (!first.isValid() || !last.isValid())
        return tr("The date is not complete.");
    if (e.allDay) {
        e.start = QDateTime(first, QTime(0, 0), QTimeZone::UTC);
        e.end = QDateTime(last.addDays(1), QTime(0, 0), QTimeZone::UTC);
    } else {
        const QTime a = QTime::fromString(f.value(QStringLiteral("startTime")).toString(), QStringLiteral("HH:mm"));
        const QTime b = QTime::fromString(f.value(QStringLiteral("endTime")).toString(), QStringLiteral("HH:mm"));
        if (!a.isValid() || !b.isValid())
            return tr("Write times like 9:30 or 14:00.");
        e.start = QDateTime(first, a, QTimeZone::UTC);
        e.end = QDateTime(last, b, QTimeZone::UTC);
    }
    if (last < first || !e.isValid())
        return tr("The event ends before it starts.");
    if (e.until.isValid() && e.until < first)
        return tr("It stops repeating before it starts.");
    if (e.crowdsItself())
        return tr("The event is too long to repeat this often.");
    load();   // changed by another window a moment ago?
    QList<Event> events = m_events;
    bool known = false;
    for (Event &old : events) {
        if (!e.uid.isEmpty() && old.uid == e.uid) {
            old = e;
            known = true;
        }
    }
    if (!known) {
        e.uid = QUuid::createUuid().toString(QUuid::WithoutBraces);
        events.append(e);
    }
    return save(events) ? QString() : tr("The event was not saved.");
}

bool Store::remove(const QString &uid)
{
    load();   // changed by another window a moment ago?
    QList<Event> events = m_events;
    events.removeIf([&uid](const Event &e) { return e.uid == uid; });
    return events.size() < m_events.size() && save(events);
}

QVariantList Store::calendarFiles() const
{
    QVariantList out;
    QStringList seen;
    for (auto place : {QStandardPaths::DownloadLocation, QStandardPaths::DocumentsLocation, QStandardPaths::DesktopLocation, QStandardPaths::HomeLocation}) {
        const QDir dir(QStandardPaths::writableLocation(place));
        const QFileInfoList files = dir.entryInfoList({QStringLiteral("*.ics")}, QDir::Files | QDir::Readable, QDir::Time);
        for (const QFileInfo &f : files) {
            if (seen.contains(f.canonicalFilePath()))
                continue;
            seen.append(f.canonicalFilePath());
            out.append(QVariantMap{{QStringLiteral("name"), f.fileName()}, {QStringLiteral("folder"), dir.dirName()}, {QStringLiteral("path"), f.absoluteFilePath()}});
        }
    }
    return out;
}

void Store::importFile(const QString &path)
{
    QFile f(path);
    if (!f.open(QIODevice::ReadOnly)) {
        Q_EMIT failed(tr("Nothing was imported"), f.errorString());
        return;
    }
    const QByteArray data = f.read(m_maxBytes + 1);
    const Ics::Result r = data.size() > m_maxBytes ? Ics::Result() : Ics::read(data);
    if (data.size() > m_maxBytes || r.tooMany) {
        Q_EMIT failed(tr("Nothing was imported"), tr("The file is too large for a calendar."));
        return;
    }
    if (!r.valid || r.events.isEmpty()) {
        Q_EMIT failed(tr("Nothing was imported"), tr("%1 holds no events.").arg(QFileInfo(path).fileName()));
        return;
    }
    // The same event again (same UID) replaces the old one.
    load();   // changed by another window a moment ago?
    QList<Event> events = m_events;
    int added = 0, replaced = 0;
    QHash<QString, qsizetype> places;
    for (qsizetype i = events.size() - 1; i >= 0; --i)
        places.insert(events.at(i).uid, i);
    for (const Event &e : r.events) {
        const auto known = places.constFind(e.uid);
        if (known != places.cend()) {
            events[*known] = e;
            ++replaced;
        } else {
            places.insert(e.uid, events.size());
            events.append(e);
            ++added;
        }
    }
    if (!save(events))
        return;
    QStringList notes{tr("%n new", nullptr, added)};
    if (replaced)
        notes.append(tr("%n updated", nullptr, replaced));
    if (r.skipped)
        notes.append(tr("%n without a usable date or length left out", nullptr, r.skipped));
    if (r.simplified)
        notes.append(tr("%n with a repeat rule Nuke Calendar cannot follow in full: check them", nullptr, r.simplified));
    Q_EMIT done(tr("Imported %1").arg(QFileInfo(path).fileName()), notes.join(QStringLiteral(", ")) + QLatin1Char('.'));
}

void Store::exportAll()
{
    const QDir dir(QStandardPaths::writableLocation(QStandardPaths::DocumentsLocation));
    const QString base = tr("Calendar %1").arg(text(QDate::currentDate()));
    QString path = dir.filePath(base + QStringLiteral(".ics"));
    for (int i = 2; QFileInfo::exists(path); ++i)
        path = dir.filePath(QStringLiteral("%1 (%2).ics").arg(base).arg(i));
    const QByteArray out = Ics::write(m_events);
    QSaveFile f(path);
    if (dir.mkpath(QStringLiteral(".")) && f.open(QIODevice::WriteOnly) && f.write(out) == out.size() && f.commit())
        Q_EMIT done(tr("Exported %n events", nullptr, int(m_events.size())), QDir::toNativeSeparators(path));
    else
        Q_EMIT failed(tr("Nothing was exported"), f.errorString());
}
