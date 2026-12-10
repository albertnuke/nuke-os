// Nuke Settings: facts about this computer and its users. MIT.
#include "systeminfo.h"
#include <QDir>
#include <QFile>
#include <QLocale>
#include <QNetworkInterface>
#include <QStorageInfo>
#include <QSysInfo>
#include <QThread>
#include <grp.h>
#include <pwd.h>
#include <unistd.h>

static QByteArray read(const QString &path)
{
    QFile f(path);
    return f.open(QIODevice::ReadOnly) ? f.readAll().trimmed() : QByteArray();
}

QString SystemInfo::hostName() const { return QSysInfo::machineHostName(); }
QString SystemInfo::kernel() const { return QStringLiteral("Linux ") + QSysInfo::kernelVersion(); }
QString SystemInfo::architecture() const { return QSysInfo::currentCpuArchitecture(); }
QString SystemInfo::qtVersion() const { return QString::fromLatin1(qVersion()); }

QString SystemInfo::processor() const
{
    QString name = QSysInfo::currentCpuArchitecture();
    const QList<QByteArray> lines = read(QStringLiteral("/proc/cpuinfo")).split('\n');
    for (const QByteArray &line : lines) {
        if (line.startsWith("model name")) {
            name = QString::fromUtf8(line.mid(line.indexOf(':') + 1)).simplified();
            break;
        }
    }
    return tr("%1, %n threads", nullptr, QThread::idealThreadCount()).arg(name);
}

QString SystemInfo::memory() const
{
    const qint64 bytes = qint64(sysconf(_SC_PHYS_PAGES)) * sysconf(_SC_PAGESIZE);
    return QLocale().formattedDataSize(bytes, 1, QLocale::DataSizeTraditionalFormat);
}

QString SystemInfo::disk() const
{
    const QStorageInfo root = QStorageInfo::root();
    const auto size = [](qint64 b) { return QLocale().formattedDataSize(b, 1, QLocale::DataSizeTraditionalFormat); };
    return tr("%1 free of %2").arg(size(root.bytesAvailable()), size(root.bytesTotal()));
}

QString SystemInfo::userName() const
{
    const passwd *p = getpwuid(getuid());
    return p ? QString::fromLocal8Bit(p->pw_name) : QString();
}

QVariantList SystemInfo::users() const
{
    QStringList admins;
    if (const group *g = getgrnam("wheel")) {
        for (char **m = g->gr_mem; *m; ++m)
            admins.append(QString::fromLocal8Bit(*m));
    }
    QVariantList out;
    const uid_t me = getuid();
    setpwent();
    while (const passwd *p = getpwent()) {
        // People, not services (login.defs UID_MIN and UID_MAX).
        if (p->pw_uid < 1000 || p->pw_uid > 60000)
            continue;
        const QString name = QString::fromLocal8Bit(p->pw_name);
        const QString full = QString::fromLocal8Bit(p->pw_gecos).section(QLatin1Char(','), 0, 0);
        out.append(QVariantMap{{QStringLiteral("name"), name}, {QStringLiteral("fullName"), full.isEmpty() ? name : full},
                               {QStringLiteral("home"), QString::fromLocal8Bit(p->pw_dir)},
                               {QStringLiteral("admin"), admins.contains(name)}, {QStringLiteral("me"), p->pw_uid == me}});
    }
    endpwent();
    return out;
}

QVariantList SystemInfo::connections() const
{
    QVariantList out;
    const QList<QNetworkInterface> all = QNetworkInterface::allInterfaces();
    for (const QNetworkInterface &i : all) {
        if (i.flags().testFlag(QNetworkInterface::IsLoopBack) || !i.flags().testFlag(QNetworkInterface::IsRunning))
            continue;
        QString address;
        const QList<QNetworkAddressEntry> entries = i.addressEntries();
        for (const QNetworkAddressEntry &e : entries) {
            if (e.ip().protocol() == QAbstractSocket::IPv4Protocol || address.isEmpty())
                address = e.ip().toString().section(QLatin1Char('%'), 0, 0);
        }
        if (!address.isEmpty())
            out.append(QVariantMap{{QStringLiteral("name"), i.name()}, {QStringLiteral("address"), address},
                                   {QStringLiteral("wireless"), i.type() == QNetworkInterface::Wifi}});
    }
    return out;
}

QVariantList SystemInfo::batteries() const
{
    QVariantList out;
    const QDir supplies(QStringLiteral("/sys/class/power_supply"));
    const QStringList names = supplies.entryList(QDir::Dirs | QDir::NoDotAndDotDot);
    for (const QString &name : names) {
        const QString dir = supplies.filePath(name);
        // "Device" is the battery of a mouse or headset.
        if (read(dir + QStringLiteral("/type")) != "Battery" || read(dir + QStringLiteral("/scope")) == "Device")
            continue;
        out.append(QVariantMap{{QStringLiteral("name"), name}, {QStringLiteral("percent"), read(dir + QStringLiteral("/capacity")).toInt()},
                               {QStringLiteral("status"), QString::fromLatin1(read(dir + QStringLiteral("/status")))}});
    }
    return out;
}
