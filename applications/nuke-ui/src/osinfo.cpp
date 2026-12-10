// Nuke.Ui: which system this is, from os-release. MIT.
#include "osinfo.h"
#include <QFile>

OsInfo::OsInfo(QObject *parent) : QObject(parent)
{
    QFile f(qEnvironmentVariable("NUKE_UI_OS_RELEASE", QStringLiteral("/etc/os-release")));
    if (!f.open(QIODevice::ReadOnly))
        return;
    const QList<QByteArray> lines = f.readAll().split('\n');
    for (const QByteArray &raw : lines) {
        const QString line = QString::fromUtf8(raw).trimmed();
        const qsizetype eq = line.indexOf(QLatin1Char('='));
        if (eq < 1 || line.startsWith(QLatin1Char('#')))
            continue;
        QString v = line.mid(eq + 1);
        if (v.size() >= 2 && (v.startsWith(QLatin1Char('"')) || v.startsWith(QLatin1Char('\''))) && v.endsWith(v.at(0)))
            v = v.mid(1, v.size() - 2);
        m_values.insert(line.left(eq), v);
    }
}

QString OsInfo::value(const QString &key, const QString &fallback) const
{
    const QString v = m_values.value(key);
    return v.isEmpty() ? fallback : v;
}
