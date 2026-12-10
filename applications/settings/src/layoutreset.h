// Nuke Settings: "Reset desktop layout". MIT.
#pragma once
#include <QObject>
#include <QUrl>
#include <QVariantList>
#include <QtQml/qqmlregistration.h>

// Replaces the user's dock, Files and labwc settings with those a new account
// gets, after copying the old ones to a folder of their own. All or nothing:
// when a file cannot be replaced, those before it are put back.
class LayoutReset : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QVariantList files READ files CONSTANT FINAL)          // {what, path}, path with ~
    Q_PROPERTY(QString backupRoot READ shownRoot CONSTANT FINAL)      // with ~
    Q_PROPERTY(QString backup READ backup NOTIFY finished FINAL)      // of the last reset; empty: there was nothing to copy
    Q_PROPERTY(QUrl backupUrl READ backupUrl NOTIFY finished FINAL)
    Q_PROPERTY(QString error READ error NOTIFY finished FINAL)
public:
    struct Paths {
        QString system;    // holds etc/skel/.config and usr/share/lxqt/wayland/labwc
        QString config;    // ~/.config
        QString backups;   // ~/.local/share/nukeos/layout-backups
    };
    // NUKE_SETTINGS_SYSTEM_ROOT names another system folder than / (development).
    explicit LayoutReset(QObject *parent = nullptr);
    explicit LayoutReset(const Paths &paths, QObject *parent = nullptr);

    QVariantList files() const;
    QString shownRoot() const { return shown(m_paths.backups); }
    QString backup() const { return m_backup; }
    QUrl backupUrl() const { return m_backup.isEmpty() ? QUrl() : QUrl::fromLocalFile(m_backup); }
    QString error() const { return m_error; }

    // The files are those of a new account already.
    Q_INVOKABLE bool isDefault() const;
    Q_INVOKABLE bool reset();
    Q_INVOKABLE static QString shown(const QString &path);   // ~ for the home folder
    // Where Files' settings wait for the next login (finish-layout-reset).
    QString pendingFile() const;
Q_SIGNALS:
    void finished();
private:
    bool run();
    bool fail(const QString &text);
    Paths m_paths;
    QString m_backup, m_error;
};
