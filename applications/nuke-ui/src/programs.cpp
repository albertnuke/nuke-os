// Nuke.Ui: starting the system's other programs. MIT.
#include "programs.h"
#include <QProcess>
#include <QStandardPaths>

bool Programs::has(const QString &program) const
{
    return !QStandardPaths::findExecutable(program).isEmpty();
}

bool Programs::start(const QString &program, const QStringList &arguments)
{
    const bool ok = has(program) && QProcess::startDetached(program, arguments);
    if (!ok)
        Q_EMIT failed(program);
    return ok;
}
