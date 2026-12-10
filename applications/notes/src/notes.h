// Nuke Notes: the notes, one text file each. MIT.
#pragma once
#include <QAbstractListModel>
#include <QDateTime>
#include <QFileSystemWatcher>
#include <QTimer>
#include <QtQml/qqmlregistration.h>

// The list shows the notes that match `search`, newest change first. A note is
// known by its file name. Typing is saved after a short pause; a file that
// another program changed in the meantime is never overwritten.
class NoteStore : public QAbstractListModel
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QString search READ search WRITE setSearch NOTIFY searchChanged FINAL)
    Q_PROPERTY(int total READ total NOTIFY changed FINAL)
    Q_PROPERTY(int count READ count NOTIFY changed FINAL)
    Q_PROPERTY(QString error READ error NOTIFY errorChanged FINAL)     // why saving fails
    Q_PROPERTY(QString folder READ folder CONSTANT FINAL)
    Q_PROPERTY(bool canRestore READ canRestore NOTIFY changed FINAL)
public:
    enum Role { NameRole = Qt::UserRole + 1, TitleRole, PreviewRole, WhenRole };
    explicit NoteStore(QObject *parent = nullptr);
    ~NoteStore() override;
    int rowCount(const QModelIndex &parent = {}) const override;
    QVariant data(const QModelIndex &index, int role) const override;
    QHash<int, QByteArray> roleNames() const override;

    QString search() const { return m_search; }
    void setSearch(const QString &search);
    int total() const { return int(m_notes.size()); }
    int count() const { return int(m_rows.size()); }
    QString error() const { return m_error; }
    QString folder() const { return m_folder; }
    bool canRestore() const { return !m_trashed.isEmpty(); }

    Q_INVOKABLE QString create();                       // the name of a new, empty note
    Q_INVOKABLE QString text(const QString &name) const;
    Q_INVOKABLE void setText(const QString &name, const QString &text);
    Q_INVOKABLE QString title(const QString &name) const;
    Q_INVOKABLE QString changedText(const QString &name) const;        // "Today, 10:20"
    Q_INVOKABLE bool has(const QString &name) const { return find(name) >= 0; }
    Q_INVOKABLE QString nameAt(int row) const { return m_rows.value(row); }
    Q_INVOKABLE int rowOf(const QString &name) const { return int(m_rows.indexOf(name)); }
    Q_INVOKABLE void leave(const QString &name);        // saves it, or drops it when empty
    Q_INVOKABLE bool remove(const QString &name);       // to the trash
    Q_INVOKABLE QString restore();                      // the note removed last
    Q_INVOKABLE void refresh();                         // reads what other programs changed
public Q_SLOTS:
    void save();
Q_SIGNALS:
    void changed();
    void searchChanged();
    void errorChanged();
    void replaced(const QString &name);                 // its text changed on the disk
    void renamed(const QString &from, const QString &to);
private:
    struct Note {
        QString name, text;
        QByteArray disk;         // what the file held when it was last read or written
        bool onDisk = false, dirty = false;
        QDateTime changed;
    };
    int find(const QString &name) const;
    QString freeName() const;
    QString path(const QString &name) const { return m_folder + QLatin1Char('/') + name; }
    bool write(Note &note);
    void arrange();
    void setError(const QString &error);
    QList<Note> m_notes;
    QStringList m_rows;
    QString m_search, m_error, m_folder, m_trashed, m_trashedName;
    QTimer m_save, m_read;
    QFileSystemWatcher m_watcher;
};
