// Nuke.Ui: which system this is, from os-release. MIT.
#pragma once
#include <QHash>
#include <QObject>
#include <QtQml/qqmlregistration.h>

// NUKE_UI_OS_RELEASE names another file than /etc/os-release (development).
class OsInfo : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    Q_PROPERTY(QString prettyName READ prettyName CONSTANT FINAL)   // "Nuke OS 0.3 Alpha"
    Q_PROPERTY(QString version READ version CONSTANT FINAL)         // "0.3 Alpha"
public:
    explicit OsInfo(QObject *parent = nullptr);
    QString prettyName() const { return value(QStringLiteral("PRETTY_NAME"), QStringLiteral("Nuke OS")); }
    QString version() const { return value(QStringLiteral("VERSION"), value(QStringLiteral("VERSION_ID"))); }
    Q_INVOKABLE QString value(const QString &key, const QString &fallback = {}) const;
private:
    QHash<QString, QString> m_values;
};
