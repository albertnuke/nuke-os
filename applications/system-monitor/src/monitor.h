// Nuke System Monitor: processor, memory, network and disks, once a second. MIT.
#pragma once
#include "procfs.h"
#include <QObject>
#include <QTimer>
#include <QVariantList>
#include <QtQml/qqmlregistration.h>

class Monitor : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QString processor READ processor CONSTANT FINAL)
    Q_PROPERTY(QString hostName READ hostName CONSTANT FINAL)
    Q_PROPERTY(qreal cpu READ cpu NOTIFY updated FINAL)                       // 0 to 1
    Q_PROPERTY(QList<qreal> cores READ cores NOTIFY updated FINAL)            // 0 to 1 each
    Q_PROPERTY(QList<qreal> cpuHistory READ cpuHistory NOTIFY updated FINAL)
    Q_PROPERTY(qreal memoryTotal READ memoryTotal NOTIFY updated FINAL)       // bytes
    Q_PROPERTY(qreal memoryUsed READ memoryUsed NOTIFY updated FINAL)
    Q_PROPERTY(qreal memoryCached READ memoryCached NOTIFY updated FINAL)
    Q_PROPERTY(qreal swapTotal READ swapTotal NOTIFY updated FINAL)
    Q_PROPERTY(qreal swapUsed READ swapUsed NOTIFY updated FINAL)
    Q_PROPERTY(QList<qreal> received READ received NOTIFY updated FINAL)      // bytes a second
    Q_PROPERTY(QList<qreal> sent READ sent NOTIFY updated FINAL)
    Q_PROPERTY(QList<qreal> diskRead READ diskRead NOTIFY updated FINAL)
    Q_PROPERTY(QList<qreal> diskWritten READ diskWritten NOTIFY updated FINAL)
    Q_PROPERTY(QVariantList interfaces READ interfaces NOTIFY updated FINAL)  // {name, address, in, out}
    Q_PROPERTY(QVariantList volumes READ volumes NOTIFY volumesChanged FINAL) // {name, path, device, type, total, used}
    Q_PROPERTY(QString uptime READ uptime NOTIFY updated FINAL)
    Q_PROPERTY(QString loadAverage READ loadAverage NOTIFY updated FINAL)
public:
    static constexpr int Samples = 61;   // the last minute

    explicit Monitor(QObject *parent = nullptr);
    QString processor() const;
    QString hostName() const;
    qreal cpu() const { return m_cpuHistory.last(); }
    QList<qreal> cores() const { return m_cores; }
    QList<qreal> cpuHistory() const { return m_cpuHistory; }
    qreal memoryTotal() const { return m_memory.value("MemTotal"); }
    qreal memoryUsed() const { return memoryTotal() - m_memory.value("MemAvailable"); }
    qreal memoryCached() const { return m_memory.value("Cached") + m_memory.value("Buffers"); }
    qreal swapTotal() const { return m_memory.value("SwapTotal"); }
    qreal swapUsed() const { return swapTotal() - m_memory.value("SwapFree"); }
    QList<qreal> received() const { return m_received; }
    QList<qreal> sent() const { return m_sent; }
    QList<qreal> diskRead() const { return m_read; }
    QList<qreal> diskWritten() const { return m_written; }
    QVariantList interfaces() const { return m_interfaces; }
    QVariantList volumes() const { return m_volumes; }
    QString uptime() const;
    QString loadAverage() const;
Q_SIGNALS:
    void updated();
    void volumesChanged();
private:
    void sample();
    void readVolumes();
    QTimer m_timer;
    qint64 m_lastMs = 0;
    int m_count = 0;
    QList<Procfs::CpuTimes> m_cpuTimes;
    QHash<QString, Procfs::Traffic> m_network, m_disks;
    QHash<QByteArray, quint64> m_memory;
    QList<qreal> m_cores, m_cpuHistory, m_received, m_sent, m_read, m_written;
    QVariantList m_interfaces, m_volumes;
};

// Amounts as people write them.
class Format : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
public:
    using QObject::QObject;
    Q_INVOKABLE QString size(qreal bytes) const;
    Q_INVOKABLE QString rate(qreal bytesPerSecond) const;
};
