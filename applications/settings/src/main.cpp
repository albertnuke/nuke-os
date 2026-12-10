// Nuke Settings. MIT.
#include <QCommandLineParser>
#include <QGuiApplication>
#include <QIcon>
#include <QQmlApplicationEngine>

int main(int argc, char **argv)
{
    QGuiApplication app(argc, argv);
    QGuiApplication::setOrganizationName(QStringLiteral("nukeos"));
    QGuiApplication::setApplicationName(QStringLiteral("nuke-settings"));
    QGuiApplication::setApplicationDisplayName(QStringLiteral("Settings"));
    QGuiApplication::setApplicationVersion(QStringLiteral(NUKE_SETTINGS_VERSION));
    QGuiApplication::setDesktopFileName(QStringLiteral("nuke-settings"));   // the Wayland app_id
    QIcon::setFallbackThemeName(QStringLiteral("Nuke"));
    QGuiApplication::setWindowIcon(QIcon::fromTheme(QStringLiteral("nuke-settings")));

    QCommandLineParser args;
    args.setApplicationDescription(QStringLiteral("Settings of Nuke OS."));
    args.addHelpOption();
    args.addVersionOption();
    const QCommandLineOption size(QStringLiteral("window-size"), QStringLiteral("Open with this size (screenshots)."), QStringLiteral("WxH"));
    args.addOption(size);
    args.addPositionalArgument(QStringLiteral("page"), QStringLiteral("appearance, display, network, sound, keyboard, power, users, time, apps or about"), QStringLiteral("[page]"));
    args.process(app);

    QVariantMap start;
    if (!args.positionalArguments().isEmpty())
        start.insert(QStringLiteral("page"), args.positionalArguments().constFirst());
    const QStringList wh = args.value(size).split(QLatin1Char('x'));
    if (wh.size() == 2 && wh.at(0).toInt() > 0 && wh.at(1).toInt() > 0) {
        start.insert(QStringLiteral("width"), wh.at(0).toInt());
        start.insert(QStringLiteral("height"), wh.at(1).toInt());
    }
    QQmlApplicationEngine engine;
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app,
                     [] { QCoreApplication::exit(1); }, Qt::QueuedConnection);
    engine.setInitialProperties(start);
    engine.loadFromModule("Nuke.Settings", "Main");
    return app.exec();
}
