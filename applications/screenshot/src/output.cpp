// Nuke Screenshot: the output of another program, up to a limit. MIT.
#include "output.h"
#include <QProcess>
#include <QTimer>
#include <memory>

void readOutput(QObject *parent, const QString &program, const QStringList &arguments, qint64 maxBytes, int ms,
                const std::function<void(const Output &)> &done)
{
    auto *process = new QProcess(parent);
    auto *limit = new QTimer(process);
    limit->setSingleShot(true);
    QObject::connect(limit, &QTimer::timeout, process, &QProcess::kill);

    const auto out = std::make_shared<Output>();
    const auto errors = std::make_shared<QByteArray>();
    const auto take = [process, out, maxBytes] {
        const QByteArray more = process->readAllStandardOutput();
        if (out->tooLarge || out->data.size() + more.size() > maxBytes) {
            out->tooLarge = true;
            out->data.clear();
            process->kill();
        } else {
            out->data += more;
        }
    };
    const auto takeErrors = [process, errors] { *errors = (*errors + process->readAllStandardError()).right(4096); };
    const auto finished = [process, out, errors, take, takeErrors, done](bool ok) {
        process->disconnect();
        process->deleteLater();
        take();
        takeErrors();
        out->ok = ok && !out->tooLarge;
        if (!out->ok)
            out->data.clear();
        out->error = QString::fromUtf8(*errors).trimmed().section(QLatin1Char('\n'), -1);
        done(*out);
    };
    QObject::connect(process, &QProcess::readyReadStandardOutput, process, take);
    QObject::connect(process, &QProcess::readyReadStandardError, process, takeErrors);
    QObject::connect(process, &QProcess::finished, process, [finished](int code, QProcess::ExitStatus status) {
        finished(status == QProcess::NormalExit && code == 0);
    });
    QObject::connect(process, &QProcess::errorOccurred, process, [finished](QProcess::ProcessError e) {
        if (e == QProcess::FailedToStart)
            finished(false);
    });
    limit->start(ms);
    process->start(program, arguments);
}
