// Nuke Screenshot: the output of another program, up to a limit. MIT.
#pragma once
#include <QByteArray>
#include <QStringList>
#include <functional>
class QObject;

struct Output {
    bool ok = false;         // it ended by itself, with code 0, within the limits
    bool tooLarge = false;
    QByteArray data;         // empty unless ok
    QString error;           // the last line it wrote to stderr
};
// Runs the program, at most `ms` long; it is stopped once it has written more
// than maxBytes. `done` is called once, unless `parent` is gone before.
void readOutput(QObject *parent, const QString &program, const QStringList &arguments, qint64 maxBytes, int ms,
                const std::function<void(const Output &)> &done);
