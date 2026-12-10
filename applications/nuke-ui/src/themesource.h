// Nuke.Ui: which of the two Ion variants to show. MIT.
#pragma once
#include <QFileSystemWatcher>
#include <QObject>
#include <QtQml/qqmlregistration.h>

// mode "auto": NUKE_UI_THEME=dark|light if set, else the user's preference
// (Nuke Settings writes it, every open app follows), else the desktop's colour
// scheme when Qt knows it, else dark (Nuke OS's desktop is dark).
class ThemeSource : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QString mode READ mode WRITE setMode NOTIFY changed FINAL)
    // "auto", "dark" or "light", kept in ~/.config/nukeos/ui.conf (theme=).
    Q_PROPERTY(QString preference READ preference WRITE setPreference NOTIFY changed FINAL)
    Q_PROPERTY(bool dark READ dark NOTIFY changed FINAL)
public:
    explicit ThemeSource(QObject *parent = nullptr);
    QString mode() const { return m_mode; }
    void setMode(const QString &mode);
    QString preference() const { return m_preference; }
    void setPreference(const QString &preference);
    bool dark() const;
Q_SIGNALS:
    void changed();
private:
    void readPreference();
    QString m_mode = QStringLiteral("auto"), m_preference = m_mode;
    QFileSystemWatcher m_watcher;
};
