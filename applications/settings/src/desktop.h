// Nuke Settings: what the desktop looks like outside the Nuke apps. MIT.
#pragma once
#include <QObject>
#include <QUrl>
#include <QVariantList>
#include <QtQml/qqmlregistration.h>

class Desktop : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QVariantList wallpapers READ wallpapers CONSTANT FINAL)   // {name, path, url}
    Q_PROPERTY(QString wallpaper READ wallpaper NOTIFY wallpaperChanged FINAL)
public:
    explicit Desktop(QObject *parent = nullptr);
    QVariantList wallpapers() const { return m_wallpapers; }
    QString wallpaper() const { return m_wallpaper; }
    // Asks the running desktop (pcmanfm-qt) to show this picture.
    Q_INVOKABLE void setWallpaper(const QString &path);
    // Tells GTK and Flatpak apps which colours to prefer. The Nuke apps have
    // their own setting (Theme.preference).
    Q_INVOKABLE bool setDark(bool dark);
Q_SIGNALS:
    void wallpaperChanged();
    void wallpaperFailed();
private:
    QVariantList m_wallpapers;
    QString m_wallpaper;
};
