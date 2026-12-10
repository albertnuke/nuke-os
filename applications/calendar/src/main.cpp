// Nuke Calendar. MIT.
#include <QCommandLineParser>
#include <QGuiApplication>
#include <QIcon>
#include <QQmlApplicationEngine>

int main(int argc, char **argv)
{
    QGuiApplication app(argc, argv);
    QGuiApplication::setOrganizationName(QStringLiteral("nukeos"));
    QGuiApplication::setApplicationName(QStringLiteral("nuke-calendar"));
    QGuiApplication::setApplicationDisplayName(QStringLiteral("Calendar"));
    QGuiApplication::setApplicationVersion(QStringLiteral(NUKE_CALENDAR_VERSION));
    QGuiApplication::setDesktopFileName(QStringLiteral("nuke-calendar"));   // the Wayland app_id
    QIcon::setFallbackThemeName(QStringLiteral("Nuke"));
    QGuiApplication::setWindowIcon(QIcon::fromTheme(QStringLiteral("nuke-calendar")));

    QCommandLineParser args;
    args.setApplicationDescription(QStringLiteral("Month, week and day, with events kept on this computer."));
    args.addHelpOption();
    args.addVersionOption();
    const QCommandLineOption size(QStringLiteral("window-size"), QStringLiteral("Open with this size (screenshots)."), QStringLiteral("WxH"));
    const QCommandLineOption view(QStringLiteral("view"), QStringLiteral("Open this view."), QStringLiteral("month|week|day"));
    args.addOptions({view, size});
    args.addPositionalArgument(QStringLiteral("file"), QStringLiteral("a calendar file (.ics) to import"), QStringLiteral("[file]"));
    args.process(app);

    QVariantMap start;
    if (!args.positionalArguments().isEmpty())
        start.insert(QStringLiteral("importPath"), args.positionalArguments().constFirst());
    const QStringList views{QStringLiteral("month"), QStringLiteral("week"), QStringLiteral("day")};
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
    engine.loadFromModule("Nuke.Calendar", "Main");
    return app.exec();
}
