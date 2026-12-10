// Nuke Settings: changing single keys of another program's settings file. MIT.
#include "inifile.h"
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QSaveFile>

QByteArray withKeys(const QByteArray &text, const QByteArray &group, const QList<QPair<QByteArray, QByteArray>> &keys)
{
    QList<QByteArray> lines = text.split('\n');
    while (!lines.isEmpty() && lines.last().trimmed().isEmpty())
        lines.removeLast();
    const QByteArray head = '[' + group + ']';
    qsizetype start = -1, end = lines.size();
    for (qsizetype i = 0; i < lines.size(); ++i) {
        const QByteArray line = lines.at(i).trimmed();
        if (start < 0 && line == head)
            start = i;
        else if (start >= 0 && line.startsWith('[')) {
            end = i;
            break;
        }
    }
    if (start < 0) {
        if (!lines.isEmpty())
            lines.append(QByteArray());
        start = lines.size();
        lines.append(head);
        end = lines.size();
    }
    while (end > start + 1 && lines.at(end - 1).trimmed().isEmpty())
        --end;
    for (const auto &[key, value] : keys) {
        bool found = false;
        for (qsizetype i = start + 1; i < end; ++i) {
            const qsizetype eq = lines.at(i).indexOf('=');
            if (eq > 0 && lines.at(i).left(eq).trimmed() == key) {
                lines[i] = key + '=' + value;
                found = true;
            }
        }
        if (!found)
            lines.insert(end++, key + '=' + value);
    }
    return lines.join('\n') + '\n';
}

bool setKeys(const QString &path, const QByteArray &group, const QList<QPair<QByteArray, QByteArray>> &keys, qint64 maxBytes)
{
    const QFileInfo info(path);
    if (info.isSymLink() || (info.exists() && !info.isFile()))
        return false;
    QByteArray before;
    if (info.exists()) {
        QFile f(path);
        if (!f.open(QIODevice::ReadOnly))
            return false;
        before = f.read(maxBytes + 1);
        if (before.size() > maxBytes || f.error() != QFile::NoError)
            return false;
    }
    const QByteArray after = withKeys(before, group, keys);
    if (after == before)
        return true;
    if (!QDir().mkpath(info.absolutePath()))
        return false;
    QSaveFile out(path);
    return out.open(QIODevice::WriteOnly) && out.write(after) == after.size() && out.commit();
}
