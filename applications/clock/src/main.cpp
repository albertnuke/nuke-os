// Nuke Clock. MIT.
#include <QCommandLineParser>
#include <QGuiApplication>
#include <QIcon>
#include <QQmlApplicationEngine>

int main(int argc, char **argv)
{
    QGuiApplication app(argc, argv);
    QGuiApplication::setOrganizationName(QStringLiteral("nukeos"));
    QGuiApplication::setApplicationName(QStringLiteral("nuke-clock"));
    QGuiApplication::setApplicationDisplayName(QStringLiteral("Clock"));
    QGuiApplication::setApplicationVersion(QStringLiteral(NUKE_CLOCK_VERSION));
    QGuiApplication::setDesktopFileName(QStringLiteral("nuke-clock"));   // the Wayland app_id
    QIcon::setFallbackThemeName(QStringLiteral("Nuke"));
    QGuiApplication::setWindowIcon(QIcon::fromTheme(QStringLiteral("nuke-clock")));

    QCommandLineParser args;
    args.setApplicationDescription(QStringLiteral("World clocks, a timer and a stopwatch."));
    args.addHelpOption();
    args.addVersionOption();
    const QCommandLineOption size(QStringLiteral("window-size"), QStringLiteral("Open with this size (screenshots)."), QStringLiteral("WxH"));
    const QCommandLineOption view(QStringLiteral("view"), QStringLiteral("Open this view."), QStringLiteral("world|timer|stopwatch"));
    args.addOptions({view, size});
    args.process(app);

    QVariantMap start;
    const QStringList views{QStringLiteral("world"), QStringLiteral("timer"), QStringLiteral("stopwatch")};
    if (views.contains(args.value(view)))
        start.insert(QStringLiteral("view"), int(views.indexOf(args.value(view))));
    const QStringList wh = args.value(size).split(QLatin1Char('x'));
    if (wh.size() == 2 && wh.at(0).toInt() > 0 && wh.at(1).toInt() > 0) {
        start.insert(QStringLiteral("width"), wh.at(0).toInt());
        start.insert(QStringLiteral("height"), wh.at(1).toInt());
    }
    QQmlApplicationEngine engine;
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app,
                     [] { QCoreApplication::exit(1); }, Qt::QueuedConnection);
    engine.setInitialProperties(start);
    engine.loadFromModule("Nuke.Clock", "Main");
    return app.exec();
}
