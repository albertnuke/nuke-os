// Nuke Settings: changing single keys of another program's settings file. MIT.
#pragma once
#include <QByteArray>
#include <QList>
#include <QPair>
#include <QString>

// `text` with the keys of [group] set to these values; every other line,
// comments included, stays as it is. The group is added if it is missing.
QByteArray withKeys(const QByteArray &text, const QByteArray &group, const QList<QPair<QByteArray, QByteArray>> &keys);

// The same on a file (created with its folder if needed, replaced at once or
// not at all). A link is followed, not replaced.
bool setKeys(const QString &path, const QByteArray &group, const QList<QPair<QByteArray, QByteArray>> &keys);
