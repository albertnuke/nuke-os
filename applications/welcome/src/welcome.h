// Nuke Welcome: what the window knows about this system and this user. MIT.
#pragma once
#include <QObject>
#include <QVariantList>
#include <QtQml/qqmlregistration.h>

class Welcome : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(bool live READ live CONSTANT FINAL)             // running from the install medium
    Q_PROPERTY(QVariantList guide READ guide CONSTANT FINAL)   // readGuide(); empty if there is none
    Q_PROPERTY(bool showAtLogin MEMBER m_showAtLogin NOTIFY showAtLoginChanged FINAL)
public:
    explicit Welcome(QObject *parent = nullptr);
    static bool isLive();
    // At login: only on the installed system, and there once (or when asked).
    static bool wantedAtLogin();
    bool live() const { return isLive(); }
    QVariantList guide() const;
    // Remembers that the window was seen, and the choice about the next login.
    Q_INVOKABLE void remember();
    Q_INVOKABLE void openDocuments();
Q_SIGNALS:
    void showAtLoginChanged();
private:
    bool m_showAtLogin = false;
};
