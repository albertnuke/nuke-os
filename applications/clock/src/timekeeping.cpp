// Nuke Clock: the stopwatch and the timer. MIT.
#include "timekeeping.h"
#include <algorithm>
#include <cmath>
#include <ctime>

static qint64 testTime = -1;
void Uptime::setForTest(qint64 ms) { testTime = ms; }

qint64 Uptime::now()
{
    if (testTime >= 0)
        return testTime;
    timespec t{};
    clock_gettime(CLOCK_BOOTTIME, &t);
    return qint64(t.tv_sec) * 1000 + t.tv_nsec / 1000000;
}

Stopwatch::Stopwatch(QObject *parent) : QObject(parent)
{
    m_tick.setInterval(33);
    connect(&m_tick, &QTimer::timeout, this, &Stopwatch::ticked);
}

double Stopwatch::elapsed() const { return double(m_before + (m_running ? Uptime::now() - m_start : 0)); }

void Stopwatch::toggle()
{
    if (m_running) {
        m_before += Uptime::now() - m_start;
        m_tick.stop();
    } else {
        m_start = Uptime::now();
        m_tick.start();
    }
    m_running = !m_running;
    Q_EMIT changed();
    Q_EMIT ticked();
}

void Stopwatch::lap()
{
    if (!m_running)
        return;
    m_marks.append(qint64(elapsed()));
    Q_EMIT changed();
}

void Stopwatch::reset()
{
    m_running = false;
    m_before = 0;
    m_tick.stop();
    m_marks.clear();
    Q_EMIT changed();
    Q_EMIT ticked();
}

QVariantList Stopwatch::laps() const
{
    QList<qint64> times;
    for (int i = 0; i < m_marks.size(); ++i)
        times.append(m_marks.at(i) - (i ? m_marks.at(i - 1) : 0));
    const bool compare = times.size() > 1;
    const qint64 best = compare ? *std::min_element(times.cbegin(), times.cend()) : -1;
    const qint64 worst = compare ? *std::max_element(times.cbegin(), times.cend()) : -1;
    QVariantList out;
    for (int i = int(times.size()) - 1; i >= 0; --i)
        out.append(QVariantMap{{QStringLiteral("number"), i + 1},
                               {QStringLiteral("time"), double(times.at(i))},
                               {QStringLiteral("total"), double(m_marks.at(i))},
                               {QStringLiteral("best"), best != worst && times.at(i) == best},
                               {QStringLiteral("worst"), best != worst && times.at(i) == worst}});
    return out;
}

QString Stopwatch::text(double ms, bool hundredths)
{
    const qint64 all = qint64(ms), s = all / 1000;
    QString t = s >= 3600 ? QStringLiteral("%1:%2").arg(s / 3600).arg(s / 60 % 60, 2, 10, QLatin1Char('0'))
                          : QStringLiteral("%1").arg(s / 60, 2, 10, QLatin1Char('0'));
    t += QStringLiteral(":%1").arg(s % 60, 2, 10, QLatin1Char('0'));
    return hundredths ? t + QStringLiteral(".%1").arg(all / 10 % 100, 2, 10, QLatin1Char('0')) : t;
}

Countdown::Countdown(QObject *parent) : QObject(parent)
{
    m_tick.setInterval(50);
    connect(&m_tick, &QTimer::timeout, this, &Countdown::check);
}

void Countdown::setSeconds(int seconds)
{
    if (started())
        return;
    m_length = qBound(0, seconds, 99 * 3600 + 59 * 60 + 59) * qint64(1000);
    Q_EMIT changed();
    Q_EMIT ticked();
}

double Countdown::remaining() const
{
    return double(m_running ? qMax<qint64>(0, m_end - Uptime::now()) : started() ? m_left : m_length);
}

// Whole seconds, rounded up: 00:00 is shown when the time is over, not before.
QString Countdown::text() const { return Stopwatch::text(std::ceil(remaining() / 1000) * 1000, false); }

void Countdown::toggle()
{
    if (m_running) {
        m_left = qint64(remaining());
        m_tick.stop();
        m_running = false;
    } else {
        if (m_length <= 0)
            return;
        m_left = started() ? m_left : m_length;
        m_end = Uptime::now() + m_left;
        m_tick.start();
        m_running = true;
    }
    Q_EMIT changed();
    Q_EMIT ticked();
}

void Countdown::add(int seconds)
{
    if (!started())
        return setSeconds(int(m_length / 1000) + seconds);
    const qint64 ms = seconds * qint64(1000);
    m_length += ms;
    m_left += ms;
    m_end += ms;
    Q_EMIT changed();
    Q_EMIT ticked();
}

void Countdown::reset()
{
    m_running = false;
    m_left = -1;
    m_tick.stop();
    Q_EMIT changed();
    Q_EMIT ticked();
}

void Countdown::check()
{
    if (!m_running)
        return;
    if (Uptime::now() < m_end) {
        Q_EMIT ticked();
        return;
    }
    reset();
    Q_EMIT finished();
}
