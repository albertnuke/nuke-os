// Nuke System Monitor: the list of processes, and ending one. MIT.
#include "processes.h"
#include <QCollator>
#include <QDir>
#include <QFileInfo>
#include <QIcon>
#include <QStandardPaths>
#include <cerrno>
#include <csignal>
#include <cstring>
#include <pwd.h>
// Nuke OS's glibc header has no __BEGIN_DECLS; C linkage here, harmless where it has.
extern "C" {
#include <sys/pidfd.h>
}
#include <sys/stat.h>
#include <unistd.h>

static QString userName(uid_t uid)
{
    static QHash<uid_t, QString> names;
    auto it = names.constFind(uid);
    if (it == names.constEnd()) {
        const passwd *p = getpwuid(uid);
        it = names.insert(uid, p ? QString::fromLocal8Bit(p->pw_name) : QString::number(uid));
    }
    return *it;
}

// The icon of the program's desktop file if it has one, else a plain one.
static QString iconFor(const QString &name)
{
    static QHash<QString, QString> icons;
    auto it = icons.constFind(name);
    if (it == icons.constEnd()) {
        QString icon;
        const QString entry = name.contains(QLatin1Char('/')) ? QString()
            : QStandardPaths::locate(QStandardPaths::ApplicationsLocation, name + QStringLiteral(".desktop"));
        const QList<QByteArray> lines = entry.isEmpty() ? QList<QByteArray>() : Procfs::read(entry).split('\n');
        for (const QByteArray &line : lines) {
            if (line.startsWith("Icon=") && icon.isEmpty())
                icon = QString::fromUtf8(line.mid(5)).trimmed();
        }
        it = icons.insert(name, !icon.isEmpty() && QIcon::hasThemeIcon(icon) ? icon : QStringLiteral("application-x-executable"));
    }
    return *it;
}

Processes::Processes(QObject *parent) : QAbstractListModel(parent)
{
    m_timer.setInterval(2000);
    connect(&m_timer, &QTimer::timeout, this, &Processes::refresh);
    m_follow.setInterval(250);
    connect(&m_follow, &QTimer::timeout, this, &Processes::follow);
}

int Processes::rowCount(const QModelIndex &parent) const
{
    return parent.isValid() ? 0 : m_rows.size();
}

QHash<int, QByteArray> Processes::roleNames() const
{
    return {{PidRole, "pid"}, {NameRole, "name"}, {CommandRole, "command"}, {UserRole, "user"},
            {CpuRole, "cpu"}, {MemoryRole, "memory"}, {MineRole, "mine"}, {IconRole, "icon"}};
}

QVariant Processes::data(const QModelIndex &index, int role) const
{
    if (!checkIndex(index, CheckIndexOption::IndexIsValid))
        return {};
    const Row &r = m_rows.at(index.row());
    switch (role) {
    case PidRole: return r.pid;
    case NameRole: return r.name;
    case CommandRole: return r.command;
    case UserRole: return r.user;
    case CpuRole: return r.cpu;
    case MemoryRole: return qreal(r.memory);
    case MineRole: return r.mine;
    case IconRole: return r.icon;
    }
    return {};
}

void Processes::setActive(bool active)
{
    if (active == m_timer.isActive())
        return;
    if (active) {
        refresh();
        // A first use of the processor is known after two readings.
        QTimer::singleShot(600, this, &Processes::refresh);
        m_timer.start();
    } else {
        m_timer.stop();
    }
    Q_EMIT activeChanged();
}

void Processes::refresh()
{
    const quint64 total = Procfs::cpuTimes(Procfs::read(QStringLiteral("/proc/stat"))).value(0).total;
    const quint64 spent = total > m_cpuTotal && m_cpuTotal > 0 ? total - m_cpuTotal : 0;
    m_cpuTotal = total;
    static const long page = sysconf(_SC_PAGESIZE);
    const uid_t me = geteuid();

    QHash<int, Row> known;
    m_all.clear();
    const QStringList entries = QDir(QStringLiteral("/proc")).entryList(QDir::Dirs | QDir::NoDotAndDotDot);
    for (const QString &entry : entries) {
        bool number = false;
        entry.toInt(&number);
        if (!number)
            continue;
        const QString dir = QStringLiteral("/proc/") + entry;
        const auto p = Procfs::process(Procfs::read(dir + QStringLiteral("/stat")));
        struct stat owner;
        if (!p || ::stat(QFile::encodeName(dir).constData(), &owner) != 0)
            continue;   // it ended meanwhile
        const Row before = m_known.value(p->pid);
        const bool same = before.pid == p->pid && before.startTime == p->startTime;
        Row r;
        r.pid = p->pid;
        r.state = p->state;
        r.ticks = p->ticks;
        r.startTime = p->startTime;
        // The kernel cuts names at 15 letters: take the rest from the command.
        QList<QByteArray> arguments = Procfs::read(dir + QStringLiteral("/cmdline")).split('\0');
        r.command = QString::fromLocal8Bit(arguments.join(' ')).trimmed();
        const QString program = QFileInfo(QString::fromLocal8Bit(arguments.value(0))).fileName();
        r.name = p->name.size() == 15 && program.startsWith(p->name) ? program : p->name;
        r.mine = owner.st_uid == me || me == 0;
        r.user = userName(owner.st_uid);
        r.icon = same ? before.icon : iconFor(r.name);
        const QList<QByteArray> pages = Procfs::read(dir + QStringLiteral("/statm")).split(' ');
        const quint64 resident = pages.value(1).toULongLong(), shared = pages.value(2).toULongLong();
        r.memory = resident > shared ? (resident - shared) * page : 0;
        r.cpu = same && spent > 0 && r.ticks > before.ticks ? qMin(1.0, qreal(r.ticks - before.ticks) / spent)
              : same && spent == 0 ? before.cpu : 0;
        known.insert(r.pid, r);
        m_all.append(r);
    }
    m_known = known;
    if (m_selected.pid) {
        const Row now = known.value(m_selected.pid);
        if (now.startTime != m_selected.startTime || now.state == 'Z')
            select(0);
    }
    arrange();
    Q_EMIT refreshed();
}

void Processes::arrange()
{
    QList<Row> rows;
    for (const Row &r : std::as_const(m_all)) {
        if (m_onlyMine && r.user != userName(geteuid()))
            continue;
        if (!m_search.isEmpty() && !r.name.contains(m_search, Qt::CaseInsensitive)
            && !r.command.contains(m_search, Qt::CaseInsensitive) && QString::number(r.pid) != m_search)
            continue;
        rows.append(r);
    }
    QCollator collator;
    collator.setCaseSensitivity(Qt::CaseInsensitive);
    const auto compare = [&](const Row &a, const Row &b) -> int {
        const auto order = [](auto x, auto y) { return x < y ? -1 : y < x ? 1 : 0; };
        if (m_sortKey == QLatin1String("cpu"))
            return order(a.cpu, b.cpu) ? order(a.cpu, b.cpu) : order(a.memory, b.memory);
        if (m_sortKey == QLatin1String("memory"))
            return order(a.memory, b.memory);
        if (m_sortKey == QLatin1String("user"))
            return collator.compare(a.user, b.user);
        if (m_sortKey == QLatin1String("name"))
            return collator.compare(a.name, b.name);
        return order(a.pid, b.pid);
    };
    std::sort(rows.begin(), rows.end(), [&](const Row &a, const Row &b) {
        const int c = compare(a, b);
        return c ? (m_descending ? c > 0 : c < 0) : a.pid < b.pid;
    });
    // Rows are filled again in place, so the view keeps its position.
    const qsizetype before = m_rows.size(), now = rows.size();
    if (now > before) {
        beginInsertRows({}, before, now - 1);
        m_rows = rows;
        endInsertRows();
    } else if (now < before) {
        beginRemoveRows({}, now, before - 1);
        m_rows = rows;
        endRemoveRows();
    } else {
        m_rows = rows;
    }
    if (now > 0)
        Q_EMIT dataChanged(index(0), index(qMin(before, now) > 0 ? qMin(before, now) - 1 : 0));
}

void Processes::setSortKey(const QString &key)
{
    if (key == m_sortKey)
        return;
    m_sortKey = key;
    // Numbers are wanted largest first, names from A.
    m_descending = key == QLatin1String("cpu") || key == QLatin1String("memory");
    arrange();
    Q_EMIT orderChanged();
}

void Processes::setDescending(bool descending)
{
    if (descending == m_descending)
        return;
    m_descending = descending;
    arrange();
    Q_EMIT orderChanged();
}

void Processes::setSearch(const QString &search)
{
    if (search == m_search)
        return;
    m_search = search;
    arrange();
    Q_EMIT filterChanged();
}

void Processes::setOnlyMine(bool mine)
{
    if (mine == m_onlyMine)
        return;
    m_onlyMine = mine;
    arrange();
    Q_EMIT filterChanged();
}

void Processes::select(int pid)
{
    if (pid == m_selected.pid)
        return;
    m_selected = m_known.value(pid);
    Q_EMIT selectedChanged();
}

int Processes::rowOf(int pid) const
{
    for (qsizetype i = 0; i < m_rows.size(); ++i) {
        if (m_rows.at(i).pid == pid)
            return int(i);
    }
    return -1;
}

void Processes::end(bool force)
{
    // "Force" may come after the list has moved on: it means the same process.
    const Row target = force && m_ending.pid ? m_ending : m_selected;
    if (target.pid == 0)
        return;   // nothing is selected
    if (target.pid == 1 || !target.mine) {
        Q_EMIT failed(target.name, tr("It belongs to another user or to the system."));
        return;
    }
    // A pidfd holds on to one process, so a number that is reused between the
    // check and the signal cannot hit another one.
    const int fd = pidfd_open(target.pid, 0);
    int error = fd < 0 ? errno : 0;
    const Procfs::Life life = fd < 0 ? Procfs::Life::Unknown : Procfs::life(target.pid, target.startTime);
    if (life == Procfs::Life::Running && pidfd_send_signal(fd, force ? SIGKILL : SIGTERM, nullptr, 0) != 0)
        error = errno;
    if (fd >= 0)
        close(fd);
    if (life == Procfs::Life::Gone || error == ESRCH) {
        Q_EMIT ended(target.name);
        refresh();
        return;
    }
    if (error == 0 && life == Procfs::Life::Unknown) {
        Q_EMIT failed(target.name, tr("Its state cannot be read, so it was left alone."));
        return;
    }
    if (error != 0) {
        Q_EMIT failed(target.name, QString::fromLocal8Bit(std::strerror(error)));
        return;
    }
    m_ending = target;
    m_forced = force;
    m_waited = 0;
    m_follow.start();
}

void Processes::follow()
{
    m_waited += m_follow.interval();
    if (Procfs::life(m_ending.pid, m_ending.startTime) == Procfs::Life::Gone) {
        m_follow.stop();
        const QString name = m_ending.name;
        m_ending = {};
        Q_EMIT ended(name);
        refresh();
    } else if (m_waited >= 3000) {
        m_follow.stop();
        if (m_forced)
            Q_EMIT failed(m_ending.name, tr("The system has not let go of it yet."));
        else
            Q_EMIT stillRunning(m_ending.name);
    }
}
