// nuke-ui-gallery: shows the Nuke design kit. MIT.
//   nuke-ui-gallery [--theme dark|light] [--scroll end]
#include <QCommandLineParser>
#include <QGuiApplication>
#include <QIcon>
#include <QQmlApplicationEngine>

int main(int argc, char **argv)
{
    QGuiApplication app(argc, argv);
    QGuiApplication::setApplicationName(QStringLiteral("nuke-ui-gallery"));
    QGuiApplication::setDesktopFileName(QStringLiteral("nuke-ui-gallery"));
    QCommandLineParser args;
    args.addHelpOption();
    args.addOption({QStringLiteral("theme"), QStringLiteral("Show the dark or the light variant."), QStringLiteral("dark|light"), QStringLiteral("auto")});
    args.addOption({QStringLiteral("scroll"), QStringLiteral("Open at the start or the end."), QStringLiteral("start|end"), QStringLiteral("start")});
    args.process(app);
    QIcon::setFallbackThemeName(QStringLiteral("Nuke"));

    QQmlApplicationEngine engine;
    engine.addImportPath(QStringLiteral(NUKE_UI_IMPORT_PATH));
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app, [] { QCoreApplication::exit(1); }, Qt::QueuedConnection);
    engine.setInitialProperties({{QStringLiteral("themeMode"), args.value(QStringLiteral("theme"))},
                                 {QStringLiteral("startAtEnd"), args.value(QStringLiteral("scroll")) == QLatin1String("end")}});
    engine.loadFromModule("Nuke.UiGallery", "Main");
    return app.exec();
}
