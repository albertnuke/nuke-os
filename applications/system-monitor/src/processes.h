// Nuke System Monitor: the list of processes, and ending one. MIT.
#pragma once
#include "procfs.h"
#include <QAbstractListModel>
#include <QTimer>
#include <QtQml/qqmlregistration.h>

class Processes : public QAbstractListModel
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(bool active READ active WRITE setActive NOTIFY activeChanged FINAL)     // read /proc only while shown
    Q_PROPERTY(QString sortKey READ sortKey WRITE setSortKey NOTIFY orderChanged FINAL)  // name, user, cpu, memory, pid
    Q_PROPERTY(bool descending READ descending WRITE setDescending NOTIFY orderChanged FINAL)
    Q_PROPERTY(QString search READ search WRITE setSearch NOTIFY filterChanged FINAL)
    Q_PROPERTY(bool onlyMine READ onlyMine WRITE setOnlyMine NOTIFY filterChanged FINAL)
    Q_PROPERTY(int selected READ selected WRITE select NOTIFY selectedChanged FINAL)      // a pid, or 0
    Q_PROPERTY(QString selectedName READ selectedName NOTIFY selectedChanged FINAL)
    Q_PROPERTY(bool selectedMine READ selectedMine NOTIFY selectedChanged FINAL)
    Q_PROPERTY(int total READ total NOTIFY refreshed FINAL)
public:
    enum Role { PidRole = Qt::UserRole, NameRole, CommandRole, UserRole, CpuRole, MemoryRole, MineRole, IconRole };

    explicit Processes(QObject *parent = nullptr);
    int rowCount(const QModelIndex &parent = {}) const override;
    QVariant data(const QModelIndex &index, int role) const override;
    QHash<int, QByteArray> roleNames() const override;

    bool active() const { return m_timer.isActive(); }
    void setActive(bool active);
    QString sortKey() const { return m_sortKey; }
    void setSortKey(const QString &key);
    bool descending() const { return m_descending; }
    void setDescending(bool descending);
    QString search() const { return m_search; }
    void setSearch(const QString &search);
    bool onlyMine() const { return m_onlyMine; }
    void setOnlyMine(bool mine);
    int selected() const { return m_selected.pid; }
    void select(int pid);
    QString selectedName() const { return m_selected.name; }
    bool selectedMine() const { return m_selected.mine; }
    int total() const { return m_all.size(); }
    Q_INVOKABLE int rowOf(int pid) const;

    // Ends the selected process: asks it to quit (SIGTERM) or, with force,
    // stops it at once (SIGKILL). Only the user's own, unless run as root.
    Q_INVOKABLE void end(bool force);
Q_SIGNALS:
    void activeChanged();
    void orderChanged();
    void filterChanged();
    void selectedChanged();
    void refreshed();
    void ended(const QString &name);
    void stillRunning(const QString &name);             // some seconds after SIGTERM
    void failed(const QString &name, const QString &reason);
private:
    struct Row {
        int pid = 0;
        QString name, command, user, icon;
        char state = '?';
        quint64 ticks = 0, startTime = 0, memory = 0;
        qreal cpu = 0;
        bool mine = false;
    };
    void refresh();
    void arrange();
    void follow();
    static bool alive(const Row &row);
    QTimer m_timer, m_follow;
    QList<Row> m_all, m_rows;
    QHash<int, Row> m_known;
    quint64 m_cpuTotal = 0;
    QString m_sortKey = QStringLiteral("cpu"), m_search;
    bool m_descending = true, m_onlyMine = false;
    Row m_selected, m_ending;
    int m_waited = 0;
    bool m_forced = false;
};
