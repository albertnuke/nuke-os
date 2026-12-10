// Nuke Calendar: the events file, and what the views ask of it. MIT.
#pragma once
#include "event.h"
#include <QFileSystemWatcher>
#include <QObject>
#include <QTimer>
#include <QUrl>
#include <QVariantList>
#include <QtQml/qqmlregistration.h>

// Dates are "yyyy-MM-dd" and times "HH:mm" towards QML: JavaScript's Date
// would bring time zones into it.
class Store : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(int revision READ revision NOTIFY changed FINAL)   // grows with every change
    Q_PROPERTY(int count READ count NOTIFY changed FINAL)
    Q_PROPERTY(QString problem READ problem NOTIFY changed FINAL) // the file cannot be used: nothing is written
public:
    explicit Store(QObject *parent = nullptr);
    Store(const QString &path, qint64 maxBytes, QObject *parent = nullptr);   // tests
    int revision() const { return m_revision; }
    int count() const { return m_events.size(); }
    QString problem() const { return m_problem; }

    // Occurrences by day: {date: [occurrence, ...]}, all-day ones first, each
    // {uid, title, location, color, allDay, start, end, from, to, starts, ends}
    // where from and to are minutes of that day.
    Q_INVOKABLE QVariantMap days(const QString &from, const QString &to) const;
    // Timed occurrences of one day with the column each takes where they overlap.
    Q_INVOKABLE QVariantList columns(const QVariantList &day) const;
    // Everything the editor shows.
    Q_INVOKABLE QVariantMap event(const QString &uid) const;
    // Adds (empty uid) or changes an event. Returns what is wrong with it, or "".
    Q_INVOKABLE QString put(const QVariantMap &fields);
    Q_INVOKABLE bool remove(const QString &uid);

    Q_INVOKABLE QVariantList calendarFiles() const;       // .ics files near at hand: {name, folder, path}
    Q_INVOKABLE void importFile(const QString &path);
    Q_INVOKABLE void exportAll();
Q_SIGNALS:
    void changed();
    void done(const QString &title, const QString &text);
    void failed(const QString &title, const QString &text);
private:
    void load();
    bool save(const QList<Event> &events);
    const QString m_path;
    const qint64 m_maxBytes;
    QString m_problem;
    QList<Event> m_events;
    QByteArray m_onDisk;
    QFileSystemWatcher m_watcher;
    QTimer m_reload;
    int m_revision = 0;
};
