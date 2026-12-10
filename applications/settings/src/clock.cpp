// Nuke Settings: the time zone and automatic time, through timedatectl. MIT.
#include "clock.h"
#include <QLocale>
#include <QProcess>
#include <QStandardPaths>
#include <QTimeZone>

Clock::Clock(QObject *parent)
    : QObject(parent), m_tool(QStandardPaths::findExecutable(QStringLiteral("timedatectl"))),
      m_zone(QString::fromLatin1(QTimeZone::systemTimeZoneId()))
{
    const QList<QByteArray> ids = QTimeZone::availableTimeZoneIds();
    for (const QByteArray &id : ids) {
        // Places and UTC; not "UTC+03:00", "Etc/GMT-3" and old short names.
        if ((id.contains('/') && !id.startsWith("Etc/")) || id == "UTC")
            m_zones.append(QString::fromLatin1(id));
    }
    m_timer.setInterval(1000);
    connect(&m_timer, &QTimer::timeout, this, &Clock::ticked);
    m_timer.start();
    read();
}

// In the chosen zone: this process keeps the zone it started with.
static QDateTime now(const QString &zone)
{
    const QTimeZone z(zone.toLatin1());
    return z.isValid() ? QDateTime::currentDateTimeUtc().toTimeZone(z) : QDateTime::currentDateTime();
}

QString Clock::time() const { return QLocale().toString(now(m_zone).time(), QLocale::ShortFormat); }
QString Clock::date() const { return QLocale().toString(now(m_zone).date(), QLocale::LongFormat); }

QStringList Clock::zones(const QString &search) const
{
    const QString words = search.trimmed().replace(QLatin1Char(' '), QLatin1Char('_'));
    return words.isEmpty() ? m_zones : m_zones.filter(words, Qt::CaseInsensitive);
}

void Clock::read()
{
    if (m_tool.isEmpty())
        return;
    auto *p = new QProcess(this);
    connect(p, &QProcess::errorOccurred, p, &QObject::deleteLater);
    connect(p, &QProcess::finished, this, [this, p] {
        p->deleteLater();
        const QList<QByteArray> lines = p->readAllStandardOutput().split('\n');
        for (const QByteArray &line : lines) {
            const QByteArray value = line.mid(line.indexOf('=') + 1).trimmed();
            if (line.startsWith("Timezone=") && !value.isEmpty())
                m_zone = QString::fromUtf8(value);
            else if (line.startsWith("NTP="))
                m_automatic = value == "yes";
            else if (line.startsWith("NTPSynchronized="))
                m_synchronized = value == "yes";
        }
        Q_EMIT changed();
        Q_EMIT ticked();
    });
    p->start(m_tool, {QStringLiteral("show"), QStringLiteral("--property=Timezone,NTP,NTPSynchronized")});
}

void Clock::run(const QStringList &arguments)
{
    if (m_tool.isEmpty() || m_busy)
        return;
    m_busy = true;
    Q_EMIT changed();
    auto *p = new QProcess(this);
    const auto done = [this, p](bool ok) {
        m_busy = false;
        p->deleteLater();
        if (!ok)
            Q_EMIT failed(QString::fromLocal8Bit(p->readAllStandardError()).trimmed());
        Q_EMIT changed();   // a switch goes back to what is true
        read();
    };
    connect(p, &QProcess::errorOccurred, this, [done](QProcess::ProcessError e) {
        if (e == QProcess::FailedToStart)
            done(false);
    });
    connect(p, &QProcess::finished, this, [done](int code, QProcess::ExitStatus status) { done(code == 0 && status == QProcess::NormalExit); });
    p->start(m_tool, arguments);
}

void Clock::setZone(const QString &zone)
{
    if (m_zones.contains(zone))
        run({QStringLiteral("set-timezone"), zone});
}

void Clock::setAutomatic(bool automatic)
{
    run({QStringLiteral("set-ntp"), automatic ? QStringLiteral("true") : QStringLiteral("false")});
}
