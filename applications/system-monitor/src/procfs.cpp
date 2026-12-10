// Nuke System Monitor: reading /proc. Plain functions, no state. MIT.
#include "procfs.h"
#include <QFile>
#include <cerrno>
#include <csignal>

namespace Procfs {

QList<CpuTimes> cpuTimes(const QByteArray &stat)
{
    QList<CpuTimes> out;
    const QList<QByteArray> lines = stat.split('\n');
    for (const QByteArray &line : lines) {
        if (!line.startsWith("cpu"))
            break;
        const QList<QByteArray> f = line.simplified().split(' ');
        CpuTimes t;
        // user nice system idle iowait irq softirq steal; guest time is
        // already part of user and nice.
        for (int i = 1; i <= 8 && i < f.size(); ++i) {
            const quint64 v = f.at(i).toULongLong();
            t.total += v;
            if (i != 4 && i != 5)
                t.busy += v;
        }
        out.append(t);
    }
    return out;
}

qreal load(const CpuTimes &before, const CpuTimes &now)
{
    // (idle and iowait can step back a little, so neither difference is sure
    // to be positive)
    if (now.total <= before.total || now.busy <= before.busy)
        return 0;
    return qMin(1.0, qreal(now.busy - before.busy) / qreal(now.total - before.total));
}

QHash<QByteArray, quint64> memory(const QByteArray &meminfo)
{
    QHash<QByteArray, quint64> out;
    const QList<QByteArray> lines = meminfo.split('\n');
    for (const QByteArray &line : lines) {
        const qsizetype colon = line.indexOf(':');
        if (colon < 1)
            continue;
        const QList<QByteArray> f = line.mid(colon + 1).simplified().split(' ');
        out.insert(line.left(colon), f.value(0).toULongLong() * (f.value(1) == "kB" ? 1024 : 1));
    }
    return out;
}

QHash<QString, Traffic> network(const QByteArray &netDev)
{
    QHash<QString, Traffic> out;
    const QList<QByteArray> lines = netDev.split('\n');
    for (const QByteArray &line : lines) {
        const qsizetype colon = line.lastIndexOf(':');
        const QList<QByteArray> f = line.mid(colon + 1).simplified().split(' ');
        if (colon > 0 && f.size() >= 9)
            out.insert(QString::fromUtf8(line.left(colon).trimmed()), {f.at(0).toULongLong(), f.at(8).toULongLong()});
    }
    return out;
}

QHash<QString, Traffic> disks(const QByteArray &diskstats)
{
    QHash<QString, Traffic> out;
    const QList<QByteArray> lines = diskstats.split('\n');
    for (const QByteArray &line : lines) {
        const QList<QByteArray> f = line.simplified().split(' ');
        if (f.size() >= 10)   // sectors here are always 512 bytes
            out.insert(QString::fromUtf8(f.at(2)), {f.at(5).toULongLong() * 512, f.at(9).toULongLong() * 512});
    }
    return out;
}

std::optional<Process> process(const QByteArray &stat)
{
    const qsizetype open = stat.indexOf('('), close = stat.lastIndexOf(')');
    if (open < 1 || close < open)
        return std::nullopt;
    const QList<QByteArray> f = stat.mid(close + 1).simplified().split(' ');   // f[0] is field 3, the state
    if (f.size() < 20 || f.at(0).isEmpty())
        return std::nullopt;
    Process p;
    p.pid = stat.left(open).trimmed().toInt();
    p.name = QString::fromUtf8(stat.mid(open + 1, close - open - 1));
    p.state = f.at(0).at(0);
    p.ticks = f.at(11).toULongLong() + f.at(12).toULongLong();
    p.startTime = f.at(19).toULongLong();
    return p;
}

QByteArray read(const QString &path)
{
    QFile f(path);
    return f.open(QIODevice::ReadOnly) ? f.readAll() : QByteArray();
}

Life life(int pid, quint64 startTime, const QString &proc)
{
    if (const auto p = process(read(QStringLiteral("%1/%2/stat").arg(proc).arg(pid))))
        return p->startTime == startTime && p->state != 'Z' && p->state != 'X' ? Life::Running : Life::Gone;
    // Not readable is not the same as gone. Signal 0 only asks.
    return kill(pid, 0) != 0 && errno == ESRCH ? Life::Gone : Life::Unknown;
}
}
