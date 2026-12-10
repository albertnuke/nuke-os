// Nuke System Monitor: processor, memory, network and disks, once a second. MIT.
#include "monitor.h"
#include <QDateTime>
#include <QElapsedTimer>
#include <QFileInfo>
#include <QLocale>
#include <QNetworkInterface>
#include <QStorageInfo>
#include <QSysInfo>

static qint64 nowMs()
{
    QElapsedTimer t;
    t.start();
    return t.msecsSinceReference();
}

static void push(QList<qreal> &history, qreal value)
{
    history.removeFirst();
    history.append(value);
}

Monitor::Monitor(QObject *parent) : QObject(parent)
{
    for (QList<qreal> *h : {&m_cpuHistory, &m_received, &m_sent, &m_read, &m_written})
        h->fill(0, Samples);
    m_cpuTimes = Procfs::cpuTimes(Procfs::read(QStringLiteral("/proc/stat")));
    m_cores.fill(0, qMax(0, m_cpuTimes.size() - 1));
    m_network = Procfs::network(Procfs::read(QStringLiteral("/proc/net/dev")));
    m_disks = Procfs::disks(Procfs::read(QStringLiteral("/proc/diskstats")));
    m_memory = Procfs::memory(Procfs::read(QStringLiteral("/proc/meminfo")));
    m_lastMs = nowMs();
    readVolumes();
    connect(&m_timer, &QTimer::timeout, this, &Monitor::sample);
    m_timer.start(1000);
}

void Monitor::sample()
{
    const qint64 ms = nowMs();
    const qreal seconds = qMax<qint64>(1, ms - m_lastMs) / 1000.0;
    m_lastMs = ms;

    const QList<Procfs::CpuTimes> times = Procfs::cpuTimes(Procfs::read(QStringLiteral("/proc/stat")));
    if (!times.isEmpty()) {
        push(m_cpuHistory, Procfs::load(m_cpuTimes.value(0), times.first()));
        m_cores.resize(times.size() - 1);
        for (qsizetype i = 1; i < times.size(); ++i)
            m_cores[i - 1] = i < m_cpuTimes.size() ? Procfs::load(m_cpuTimes.at(i), times.at(i)) : 0;
        m_cpuTimes = times;
    }
    m_memory = Procfs::memory(Procfs::read(QStringLiteral("/proc/meminfo")));

    // Counters may start again at 0 (a device that came back).
    const auto perSecond = [seconds](quint64 before, quint64 now) { return now > before ? (now - before) / seconds : 0.0; };
    const auto network = Procfs::network(Procfs::read(QStringLiteral("/proc/net/dev")));
    qreal in = 0, out = 0;
    m_interfaces.clear();
    const QList<QNetworkInterface> all = QNetworkInterface::allInterfaces();
    for (const QNetworkInterface &i : all) {
        const QString name = i.name();
        if (i.flags().testFlag(QNetworkInterface::IsLoopBack) || !network.contains(name))
            continue;
        // Bridges and tunnels carry what a real device already counted.
        const bool real = QFileInfo::exists(QStringLiteral("/sys/class/net/%1/device").arg(name));
        const Procfs::Traffic before = m_network.value(name, network.value(name)), now = network.value(name);
        const qreal down = perSecond(before.in, now.in), up = perSecond(before.out, now.out);
        if (real) {
            in += down;
            out += up;
        }
        if (!i.flags().testFlag(QNetworkInterface::IsRunning))
            continue;
        QString address;
        const QList<QNetworkAddressEntry> entries = i.addressEntries();
        for (const QNetworkAddressEntry &e : entries) {
            if (e.ip().protocol() == QAbstractSocket::IPv4Protocol || address.isEmpty())
                address = e.ip().toString().section(QLatin1Char('%'), 0, 0);
        }
        m_interfaces.append(QVariantMap{{QStringLiteral("name"), name}, {QStringLiteral("address"), address},
                                        {QStringLiteral("wireless"), i.type() == QNetworkInterface::Wifi},
                                        {QStringLiteral("in"), down}, {QStringLiteral("out"), up}});
    }
    m_network = network;
    push(m_received, in);
    push(m_sent, out);

    const auto disks = Procfs::disks(Procfs::read(QStringLiteral("/proc/diskstats")));
    qreal read = 0, written = 0;
    for (auto it = disks.cbegin(); it != disks.cend(); ++it) {
        // Whole disks only; partitions, loop, RAM and mapped devices repeat them.
        if (!QFileInfo::exists(QStringLiteral("/sys/block/%1/device").arg(it.key())))
            continue;
        const Procfs::Traffic before = m_disks.value(it.key(), it.value());
        read += perSecond(before.in, it->in);
        written += perSecond(before.out, it->out);
    }
    m_disks = disks;
    push(m_read, read);
    push(m_written, written);

    if (++m_count % 10 == 0)
        readVolumes();
    Q_EMIT updated();
}

void Monitor::readVolumes()
{
    m_volumes.clear();
    QStringList seen;
    const QList<QStorageInfo> mounted = QStorageInfo::mountedVolumes();
    for (const QStorageInfo &v : mounted) {
        const QString device = QString::fromUtf8(v.device());
        // Real devices, each once, and whatever the system itself runs from.
        if (!v.isValid() || !v.isReady() || v.bytesTotal() <= 0 || seen.contains(device))
            continue;
        if (!v.isRoot() && (!device.startsWith(QLatin1String("/dev/")) || device.startsWith(QLatin1String("/dev/loop"))))
            continue;
        if (!QFileInfo(v.rootPath()).isDir())
            continue;
        seen.append(device);
        m_volumes.append(QVariantMap{
            {QStringLiteral("name"), v.isRoot() ? tr("System") : v.name().isEmpty() ? QFileInfo(v.rootPath()).fileName() : v.name()},
            {QStringLiteral("path"), v.rootPath()},
            {QStringLiteral("device"), device},
            {QStringLiteral("type"), QString::fromUtf8(v.fileSystemType())},
            {QStringLiteral("total"), v.bytesTotal()},
            {QStringLiteral("free"), v.bytesAvailable()},
            {QStringLiteral("used"), v.bytesTotal() - v.bytesFree()}});
    }
    Q_EMIT volumesChanged();
}

QString Monitor::processor() const
{
    const QList<QByteArray> lines = Procfs::read(QStringLiteral("/proc/cpuinfo")).split('\n');
    for (const QByteArray &line : lines) {
        if (line.startsWith("model name"))
            return QString::fromUtf8(line.mid(line.indexOf(':') + 1)).simplified();
    }
    return QSysInfo::currentCpuArchitecture();
}

QString Monitor::hostName() const { return QSysInfo::machineHostName(); }

QString Monitor::uptime() const
{
    const qint64 minutes = qint64(Procfs::read(QStringLiteral("/proc/uptime")).split(' ').value(0).toDouble()) / 60;
    if (minutes >= 24 * 60)
        return tr("%1 d %2 h").arg(minutes / (24 * 60)).arg(minutes / 60 % 24);
    return minutes >= 60 ? tr("%1 h %2 min").arg(minutes / 60).arg(minutes % 60) : tr("%1 min").arg(minutes);
}

QString Monitor::loadAverage() const
{
    return QString::fromUtf8(Procfs::read(QStringLiteral("/proc/loadavg"))).section(QLatin1Char(' '), 0, 2).replace(QLatin1Char(' '), QStringLiteral("  "));
}

QString Format::size(qreal bytes) const
{
    return QLocale().formattedDataSize(qint64(bytes), bytes < 10 * 1024 * 1024 ? 0 : 1, QLocale::DataSizeTraditionalFormat);
}

QString Format::rate(qreal bytesPerSecond) const
{
    return tr("%1/s").arg(bytesPerSecond < 1024 ? QLocale().formattedDataSize(qint64(bytesPerSecond))
                                                : QLocale().formattedDataSize(qint64(bytesPerSecond), 1, QLocale::DataSizeTraditionalFormat));
}
