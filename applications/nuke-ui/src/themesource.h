// Nuke.Ui: which of the two Ion variants to show. MIT.
#pragma once
#include <QObject>
#include <QtQml/qqmlregistration.h>

// mode "auto": NUKE_UI_THEME=dark|light if set, else the desktop's colour
// scheme when Qt knows it, else dark (Nuke OS's desktop is dark).
class ThemeSource : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QString mode READ mode WRITE setMode NOTIFY changed FINAL)
    Q_PROPERTY(bool dark READ dark NOTIFY changed FINAL)
public:
    explicit ThemeSource(QObject *parent = nullptr);
    QString mode() const { return m_mode; }
    void setMode(const QString &mode);
    bool dark() const;
Q_SIGNALS:
    void changed();
private:
    QString m_mode = QStringLiteral("auto");
};
