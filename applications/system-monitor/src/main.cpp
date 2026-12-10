// Nuke System Monitor. MIT.
#include <QCommandLineParser>
#include <QGuiApplication>
#include <QIcon>
#include <QQmlApplicationEngine>

int main(int argc, char **argv)
{
    QGuiApplication app(argc, argv);
    QGuiApplication::setOrganizationName(QStringLiteral("nukeos"));
    QGuiApplication::setApplicationName(QStringLiteral("nuke-system-monitor"));
    QGuiApplication::setApplicationDisplayName(QStringLiteral("System Monitor"));
    QGuiApplication::setApplicationVersion(QStringLiteral(NUKE_SYSTEM_MONITOR_VERSION));
    QGuiApplication::setDesktopFileName(QStringLiteral("nuke-system-monitor"));   // the Wayland app_id
    QIcon::setFallbackThemeName(QStringLiteral("Nuke"));
    QGuiApplication::setWindowIcon(QIcon::fromTheme(QStringLiteral("nuke-system-monitor")));

    QCommandLineParser args;
    args.setApplicationDescription(QStringLiteral("Processor, memory, network, disks and processes."));
    args.addHelpOption();
    args.addVersionOption();
    const QCommandLineOption view(QStringLiteral("view"), QStringLiteral("Open this page."), QStringLiteral("overview|processes|network|disks"), QStringLiteral("overview"));
    const QCommandLineOption size(QStringLiteral("window-size"), QStringLiteral("Open with this size (screenshots)."), QStringLiteral("WxH"));
    args.addOptions({view, size});
    args.process(app);

    const QStringList views{QStringLiteral("overview"), QStringLiteral("processes"), QStringLiteral("network"), QStringLiteral("disks")};
    QVariantMap start{{QStringLiteral("page"), qMax(0, int(views.indexOf(args.value(view))))}};
    const QStringList wh = args.value(size).split(QLatin1Char('x'));
    if (wh.size() == 2 && wh.at(0).toInt() > 0 && wh.at(1).toInt() > 0) {
        start.insert(QStringLiteral("width"), wh.at(0).toInt());
        start.insert(QStringLiteral("height"), wh.at(1).toInt());
    }
    QQmlApplicationEngine engine;
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app,
                     [] { QCoreApplication::exit(1); }, Qt::QueuedConnection);
    engine.setInitialProperties(start);
    engine.loadFromModule("Nuke.SystemMonitor", "Main");
    return app.exec();
}
