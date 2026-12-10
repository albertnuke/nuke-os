// Nuke System Monitor: reading /proc. Plain functions, no state. MIT.
#pragma once
#include <QByteArray>
#include <QHash>
#include <QList>
#include <QString>
#include <optional>

namespace Procfs {
struct CpuTimes { quint64 busy = 0, total = 0; };
// /proc/stat: the first entry is all processors together, then each one.
QList<CpuTimes> cpuTimes(const QByteArray &stat);
// The share of time between two readings that was busy, 0 to 1.
qreal load(const CpuTimes &before, const CpuTimes &now);

// /proc/meminfo, in bytes.
QHash<QByteArray, quint64> memory(const QByteArray &meminfo);

struct Traffic { quint64 in = 0, out = 0; };   // bytes
QHash<QString, Traffic> network(const QByteArray &netDev);     // received, sent
QHash<QString, Traffic> disks(const QByteArray &diskstats);    // read, written

struct Process {
    int pid = 0;
    QString name;
    char state = '?';
    quint64 ticks = 0;       // processor time used
    quint64 startTime = 0;   // with the pid, names one process for good
};
// /proc/<pid>/stat; the name may hold spaces and brackets.
std::optional<Process> process(const QByteArray &stat);

QByteArray read(const QString &path);

// Whether a process still runs. Unknown: it exists, but its state cannot be read.
enum class Life { Running, Gone, Unknown };
Life life(int pid, quint64 startTime, const QString &proc = QStringLiteral("/proc"));
}
