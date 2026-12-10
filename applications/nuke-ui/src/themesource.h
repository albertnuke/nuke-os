// Nuke.Ui: which of the two Ion variants to show. MIT.
#pragma once
#include <QFileSystemWatcher>
#include <QObject>
#include <QVariant>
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
    Q_PROPERTY(QString accentName READ accentName WRITE setAccentName NOTIFY changed FINAL)        // accent=
    Q_PROPERTY(bool reducedMotion READ reducedMotion WRITE setReducedMotion NOTIFY changed FINAL)  // reducedMotion=
    Q_PROPERTY(bool dark READ dark NOTIFY changed FINAL)
public:
    explicit ThemeSource(QObject *parent = nullptr);
    QString mode() const { return m_mode; }
    void setMode(const QString &mode);
    QString preference() const { return m_preference; }
    void setPreference(const QString &preference);
    QString accentName() const { return m_accent; }
    void setAccentName(const QString &name);
    bool reducedMotion() const;
    void setReducedMotion(bool reduced);
    bool dark() const;
Q_SIGNALS:
    void changed();
private:
    void read();
    void write(const QString &key, const QVariant &value);
    QString m_mode = QStringLiteral("auto"), m_preference = m_mode, m_accent = QStringLiteral("ion");
    bool m_reducedMotion = false;
    QFileSystemWatcher m_watcher;
};
