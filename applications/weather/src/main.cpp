// Nuke Weather: current conditions and a 7-day forecast from Open-Meteo. MIT.
#include <QCommandLineParser>
#include <QGuiApplication>
#include <QIcon>
#include <QQmlApplicationEngine>

int main(int argc, char **argv)
{
    QGuiApplication app(argc, argv);
    QGuiApplication::setOrganizationName(QStringLiteral("nukeos"));
    QGuiApplication::setApplicationName(QStringLiteral("nuke-weather"));
    QGuiApplication::setApplicationDisplayName(QStringLiteral("Weather"));
    QGuiApplication::setApplicationVersion(QStringLiteral(NUKE_WEATHER_VERSION));
    QGuiApplication::setDesktopFileName(QStringLiteral("nuke-weather"));   // the Wayland app_id
    QIcon::setFallbackThemeName(QStringLiteral("Nuke"));
    QGuiApplication::setWindowIcon(QIcon::fromTheme(QStringLiteral("nuke-weather")));

    QCommandLineParser args;
    args.setApplicationDescription(QStringLiteral("Weather for a place you choose. Data by Open-Meteo.com."));
    args.addHelpOption();
    args.addVersionOption();
    const QCommandLineOption city(QStringLiteral("city"), QStringLiteral("Show (and remember) the first match for this city."), QStringLiteral("name"));
    const QCommandLineOption search(QStringLiteral("search"), QStringLiteral("Open the city search with this text."), QStringLiteral("text"));
    // For screenshots and tests (README.md).
    const QCommandLineOption scroll(QStringLiteral("scroll"), QStringLiteral("Open the forecast at the start or the end."), QStringLiteral("start|end"));
    const QCommandLineOption size(QStringLiteral("window-size"), QStringLiteral("Open with this size."), QStringLiteral("WxH"));
    args.addOptions({city, search, scroll, size});
    args.process(app);

    QVariantMap start{{QStringLiteral("startCity"), args.value(city)},
                      {QStringLiteral("startSearch"), args.value(search)},
                      {QStringLiteral("startAtEnd"), args.value(scroll) == QLatin1String("end")}};
    const QStringList wh = args.value(size).split(QLatin1Char('x'));
    if (wh.size() == 2 && wh.at(0).toInt() > 0 && wh.at(1).toInt() > 0) {
        start.insert(QStringLiteral("width"), wh.at(0).toInt());
        start.insert(QStringLiteral("height"), wh.at(1).toInt());
    }

    QQmlApplicationEngine engine;
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app,
                     [] { QCoreApplication::exit(1); }, Qt::QueuedConnection);
    engine.setInitialProperties(start);
    engine.loadFromModule("Nuke.Weather", "Main");
    return app.exec();
}
