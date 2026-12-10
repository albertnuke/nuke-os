// Nuke Update Notifier: the panel icon and whether it comes at login. MIT.
#pragma once
#include <QMenu>
#include <QObject>
#include <QQmlEngine>
#include <QSystemTrayIcon>
#include <QtQml/qqmlregistration.h>

// There is nothing to check for yet (no package repository before Nuke OS
// 0.4), so this makes no network requests and the icon is off until the user
// turns it on.
class Notifier : public QObject
{
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "org.nukeos.UpdateNotifier")
    QML_ELEMENT
    QML_SINGLETON
    Q_PROPERTY(bool iconShown READ iconShown WRITE setIconShown NOTIFY iconShownChanged FINAL)
    Q_PROPERTY(QString news READ news CONSTANT FINAL)
public:
    static Notifier *self();
    static Notifier *create(QQmlEngine *, QJSEngine *);
    bool iconShown() const { return m_icon.isVisible(); }
    void setIconShown(bool shown);       // now, and at every login
    void showIcon();                     // now
    QString news() const { return tr("System updates arrive in Nuke OS 0.4 with the Nuke package repository."); }
    static QString autostartPath();
public Q_SLOTS:
    Q_SCRIPTABLE void Open() { Q_EMIT openRequested(); }   // a second start
Q_SIGNALS:
    void iconShownChanged();
    void openRequested();
    void failed(const QString &reason);
private:
    Notifier();
    QMenu m_menu;
    QSystemTrayIcon m_icon;
};
