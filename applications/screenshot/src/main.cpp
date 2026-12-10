// Nuke Screenshot: the screen, one window or a part of the screen. MIT.
#include "capture.h"
#include <QCommandLineParser>
#include <QGuiApplication>
#include <QIcon>
#include <QQmlApplicationEngine>
#include <cstdio>

int main(int argc, char **argv)
{
    QGuiApplication app(argc, argv);
    QGuiApplication::setOrganizationName(QStringLiteral("nukeos"));
    QGuiApplication::setApplicationName(QStringLiteral("nuke-screenshot"));
    QGuiApplication::setApplicationDisplayName(QStringLiteral("Screenshot"));
    QGuiApplication::setApplicationVersion(QStringLiteral(NUKE_SCREENSHOT_VERSION));
    QGuiApplication::setDesktopFileName(QStringLiteral("nuke-screenshot"));   // the Wayland app_id
    QGuiApplication::setQuitOnLastWindowClosed(false);   // it hides while it takes the picture
    QIcon::setFallbackThemeName(QStringLiteral("Nuke"));
    QGuiApplication::setWindowIcon(QIcon::fromTheme(QStringLiteral("nuke-screenshot")));

    QCommandLineParser args;
    args.setApplicationDescription(QStringLiteral("Takes a picture of the screen, a window or a part of the screen."));
    args.addHelpOption();
    args.addVersionOption();
    const QCommandLineOption mode(QStringLiteral("mode"), QStringLiteral("Start at once: the whole screen, a part of it, or the list of windows."), QStringLiteral("screen|region|window"));
    const QCommandLineOption delay(QStringLiteral("delay"), QStringLiteral("Wait this many seconds first."), QStringLiteral("seconds"), QStringLiteral("0"));
    const QCommandLineOption save(QStringLiteral("save"), QStringLiteral("With --mode screen or region: save the picture, print its path and quit."));
    args.addOptions({mode, delay, save});
    args.process(app);
    const QString chosen = args.value(mode);
    if (args.isSet(mode) && chosen != QLatin1String("screen") && chosen != QLatin1String("region") && chosen != QLatin1String("window")) {
        std::fprintf(stderr, "nuke-screenshot: --mode is screen, region or window\n");
        return 2;
    }

    QQmlApplicationEngine engine;
    engine.addImageProvider(QStringLiteral("shot"), new ShotProvider);
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app,
                     [] { QCoreApplication::exit(1); }, Qt::QueuedConnection);
    engine.setInitialProperties({{QStringLiteral("startMode"), chosen},
                                 {QStringLiteral("startDelay"), qBound(0, args.value(delay).toInt(), 60)},
                                 {QStringLiteral("saveAndQuit"), args.isSet(save)},
                                 {QStringLiteral("visible"), chosen.isEmpty() || chosen == QLatin1String("window")}});
    engine.loadFromModule("Nuke.Screenshot", "Main");
    return app.exec();
}
