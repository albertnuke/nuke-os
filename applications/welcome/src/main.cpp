// Nuke Welcome Center: the first-login window of Nuke OS. MIT.
//
// Started from XDG autostart at login on the installed system only
// (nuke-welcome --first-run exits at once in the live session; elsewhere it
// is shown once per user, then only if "Show at every login" is on) and from
// the menu ("Welcome"). State: ~/.config/nukeos/welcome.conf.
#include "welcome.h"
#include <QCommandLineParser>
#include <QFileInfo>
#include <QGuiApplication>
#include <QIcon>
#include <QLocalServer>
#include <QLocalSocket>
#include <QQmlApplicationEngine>
#include <QQuickWindow>
#include <QStandardPaths>
#include <cstdio>
#include <cstring>
#include <unistd.h>

// Single instance: the socket lives in the user's own runtime directory
// ($XDG_RUNTIME_DIR, else Qt's RuntimeLocation), never under a shared /tmp
// name another user could take. A directory that is not ours or is writable
// by others is not used; then there is simply no single-instance check.
static QString instanceSocketPath()
{
    const auto usable = [](const QString &dir) {
        const QFileInfo fi(dir);
        return !dir.isEmpty() && fi.isAbsolute() && fi.isDir() && fi.ownerId() == getuid()
            && !(fi.permissions() & (QFileDevice::WriteGroup | QFileDevice::WriteOther));
    };
    QString dir = qEnvironmentVariable("XDG_RUNTIME_DIR");
    if (!usable(dir))
        dir = QStandardPaths::writableLocation(QStandardPaths::RuntimeLocation);
    return usable(dir) ? dir + QStringLiteral("/nuke-welcome.socket") : QString();
}

// Returns false only when another instance answered (it raises its window).
// Any failure to listen is logged and the window is shown anyway.
static bool claimSingleInstance(QLocalServer &server, const QString &path)
{
    if (path.isEmpty()) {
        std::fputs("nuke-welcome: no private runtime directory, single-instance check skipped\n", stderr);
        return true;
    }
    {
        QLocalSocket probe;
        probe.connectToServer(path);
        if (probe.waitForConnected(300))
            return false;
    }
    server.setSocketOptions(QLocalServer::UserAccessOption);
    if (server.listen(path))
        return true;
    // Nobody answered the probe, so a socket file left there is stale.
    if (server.serverError() == QAbstractSocket::AddressInUseError && QLocalServer::removeServer(path)
        && server.listen(path))
        return true;
    std::fprintf(stderr, "nuke-welcome: cannot listen on %s: %s\n", qPrintable(path),
                 qPrintable(server.errorString()));
    return true;
}

int main(int argc, char **argv)
{
    // Before the GUI starts: most logins end here.
    for (int i = 1; i < argc; ++i) {
        if (std::strcmp(argv[i], "--first-run") == 0 && !Welcome::wantedAtLogin())
            return 0;
    }

    QGuiApplication app(argc, argv);
    QGuiApplication::setApplicationName(QStringLiteral("nuke-welcome"));
    QGuiApplication::setApplicationDisplayName(QStringLiteral("Welcome"));
    QGuiApplication::setApplicationVersion(QStringLiteral(NUKE_WELCOME_VERSION));
    QGuiApplication::setDesktopFileName(QStringLiteral("nuke-welcome"));   // the Wayland app_id
    QIcon::setFallbackThemeName(QStringLiteral("Nuke"));
    QGuiApplication::setWindowIcon(QIcon::fromTheme(QStringLiteral("nukeos")));

    QCommandLineParser args;
    args.setApplicationDescription(QStringLiteral("First steps with Nuke OS."));
    args.addHelpOption();
    args.addVersionOption();
    const QCommandLineOption first(QStringLiteral("first-run"), QStringLiteral("At login: show the window only if it is wanted."));
    const QCommandLineOption view(QStringLiteral("view"), QStringLiteral("Open this page."), QStringLiteral("home|apps|guide|credits"), QStringLiteral("home"));
    const QCommandLineOption size(QStringLiteral("window-size"), QStringLiteral("Open with this size (screenshots)."), QStringLiteral("WxH"));
    args.addOptions({first, view, size});
    args.process(app);

    // One window: a second start (the menu entry) raises it.
    QLocalServer server;
    if (!claimSingleInstance(server, instanceSocketPath()))
        return 0;

    QVariantMap start{{QStringLiteral("page"), args.value(view)}};
    const QStringList wh = args.value(size).split(QLatin1Char('x'));
    if (wh.size() == 2 && wh.at(0).toInt() > 0 && wh.at(1).toInt() > 0) {
        start.insert(QStringLiteral("width"), wh.at(0).toInt());
        start.insert(QStringLiteral("height"), wh.at(1).toInt());
    }
    QQmlApplicationEngine engine;
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app,
                     [] { QCoreApplication::exit(1); }, Qt::QueuedConnection);
    engine.setInitialProperties(start);
    engine.loadFromModule("Nuke.Welcome", "Main");
    QObject::connect(&server, &QLocalServer::newConnection, &engine, [&] {
        delete server.nextPendingConnection();
        if (auto *window = qobject_cast<QQuickWindow *>(engine.rootObjects().value(0))) {
            window->show();
            window->raise();
            window->requestActivate();
        }
    });
    return app.exec();
}
