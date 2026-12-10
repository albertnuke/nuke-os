// Nuke Clock: the stopwatch and the timer. MIT.
#pragma once
#include <QObject>
#include <QTimer>
#include <QVariantList>
#include <QtQml/qqmlregistration.h>

// Milliseconds since boot, time asleep included: neither a suspended computer
// nor a changed clock makes a timer wrong.
class Uptime
{
public:
    static qint64 now();
    static void setForTest(qint64 ms);   // -1: the real one
};

class Stopwatch : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(bool running READ running NOTIFY changed FINAL)
    Q_PROPERTY(double elapsed READ elapsed NOTIFY ticked FINAL)        // ms
    // Newest first: {number, time, total, best, worst}; times in ms.
    Q_PROPERTY(QVariantList laps READ laps NOTIFY changed FINAL)
public:
    explicit Stopwatch(QObject *parent = nullptr);
    bool running() const { return m_running; }
    double elapsed() const;
    QVariantList laps() const;
    Q_INVOKABLE void toggle();
    Q_INVOKABLE void lap();
    Q_INVOKABLE void reset();
    Q_INVOKABLE static QString text(double ms, bool hundredths);       // "1:02:03.45"
Q_SIGNALS:
    void changed();
    void ticked();
private:
    QTimer m_tick;
    bool m_running = false;
    qint64 m_before = 0, m_start = 0;
    QList<qint64> m_marks;   // the total at each lap
};

class Countdown : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(int seconds READ seconds WRITE setSeconds NOTIFY changed FINAL)
    Q_PROPERTY(bool running READ running NOTIFY changed FINAL)
    Q_PROPERTY(bool started READ started NOTIFY changed FINAL)         // running or paused
    Q_PROPERTY(double remaining READ remaining NOTIFY ticked FINAL)    // ms
    Q_PROPERTY(QString text READ text NOTIFY ticked FINAL)
    Q_PROPERTY(QString full READ full NOTIFY changed FINAL)            // the whole length
public:
    explicit Countdown(QObject *parent = nullptr);
    int seconds() const { return int(m_length / 1000); }
    void setSeconds(int seconds);
    bool running() const { return m_running; }
    bool started() const { return m_left >= 0; }
    double remaining() const;
    QString text() const;
    QString full() const { return Stopwatch::text(double(m_length), false); }
    Q_INVOKABLE void toggle();
    Q_INVOKABLE void add(int seconds);
    Q_INVOKABLE void reset();
    void check();
Q_SIGNALS:
    void changed();
    void ticked();
    void finished();
private:
    QTimer m_tick;
    bool m_running = false;
    qint64 m_length = 300000, m_left = -1, m_end = 0;
};
