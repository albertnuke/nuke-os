// Nuke Notes. MIT.
#include <QCommandLineParser>
#include <QGuiApplication>
#include <QIcon>
#include <QQmlApplicationEngine>

int main(int argc, char **argv)
{
    QGuiApplication app(argc, argv);
    QGuiApplication::setOrganizationName(QStringLiteral("nukeos"));
    QGuiApplication::setApplicationName(QStringLiteral("nuke-notes"));
    QGuiApplication::setApplicationDisplayName(QStringLiteral("Notes"));
    QGuiApplication::setApplicationVersion(QStringLiteral(NUKE_NOTES_VERSION));
    QGuiApplication::setDesktopFileName(QStringLiteral("nuke-notes"));   // the Wayland app_id
    QIcon::setFallbackThemeName(QStringLiteral("Nuke"));
    QGuiApplication::setWindowIcon(QIcon::fromTheme(QStringLiteral("nuke-notes")));

    QCommandLineParser args;
    args.setApplicationDescription(QStringLiteral("Plain text notes, kept on this computer."));
    args.addHelpOption();
    args.addVersionOption();
    const QCommandLineOption size(QStringLiteral("window-size"), QStringLiteral("Open with this size (screenshots)."), QStringLiteral("WxH"));
    const QCommandLineOption fresh(QStringLiteral("new"), QStringLiteral("Start with a new note."));
    args.addOptions({fresh, size});
    args.process(app);

    QVariantMap start;
    if (args.isSet(fresh))
        start.insert(QStringLiteral("startNew"), true);
    const QStringList wh = args.value(size).split(QLatin1Char('x'));
    if (wh.size() == 2 && wh.at(0).toInt() > 0 && wh.at(1).toInt() > 0) {
        start.insert(QStringLiteral("width"), wh.at(0).toInt());
        start.insert(QStringLiteral("height"), wh.at(1).toInt());
    }
    QQmlApplicationEngine engine;
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app,
                     [] { QCoreApplication::exit(1); }, Qt::QueuedConnection);
    engine.setInitialProperties(start);
    engine.loadFromModule("Nuke.Notes", "Main");
    return app.exec();
}
