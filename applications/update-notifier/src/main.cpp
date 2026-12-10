// Nuke Update Notifier. MIT.
// Without options: the window. --tray (at login, if turned on): the panel icon
// only; the window opens from it. One process per session, found on D-Bus.
#include "notifier.h"
#include <QApplication>
#include <QCommandLineParser>
#include <QDBusConnection>
#include <QDBusMessage>
#include <QFile>
#include <QIcon>
#include <QQmlApplicationEngine>
#include <QQuickWindow>

int main(int argc, char **argv)
{
    QApplication app(argc, argv);   // QSystemTrayIcon and its menu are widgets
    QApplication::setApplicationName(QStringLiteral("nuke-update-notifier"));
    QApplication::setApplicationDisplayName(QStringLiteral("System Updates"));
    QApplication::setApplicationVersion(QStringLiteral(NUKE_UPDATE_NOTIFIER_VERSION));
    QApplication::setDesktopFileName(QStringLiteral("nuke-update-notifier"));   // the Wayland app_id
    QApplication::setQuitOnLastWindowClosed(false);
    QIcon::setFallbackThemeName(QStringLiteral("Nuke"));
    QApplication::setWindowIcon(QIcon::fromTheme(QStringLiteral("nuke-update-notifier")));

    QCommandLineParser args;
    args.setApplicationDescription(QStringLiteral("Says how Nuke OS and its apps are updated."));
    args.addHelpOption();
    args.addVersionOption();
    const QCommandLineOption tray(QStringLiteral("tray"), QStringLiteral("Show the panel icon, not the window."));
    const QCommandLineOption size(QStringLiteral("window-size"), QStringLiteral("Open with this size (screenshots)."), QStringLiteral("WxH"));
    args.addOptions({tray, size});
    args.process(app);

    const QString name = QStringLiteral("org.nukeos.UpdateNotifier"), path = QStringLiteral("/org/nukeos/UpdateNotifier");
    Notifier *notifier = Notifier::self();
    QDBusConnection bus = QDBusConnection::sessionBus();
    bus.registerObject(path, notifier, QDBusConnection::ExportScriptableSlots);
    if (bus.isConnected() && !bus.registerService(name)) {
        if (!args.isSet(tray))
            bus.call(QDBusMessage::createMethodCall(name, path, name, QStringLiteral("Open")));
        return 0;
    }

    QVariantMap start;
    const QStringList wh = args.value(size).split(QLatin1Char('x'));
    if (wh.size() == 2 && wh.at(0).toInt() > 0 && wh.at(1).toInt() > 0)
        start = {{QStringLiteral("width"), wh.at(0).toInt()}, {QStringLiteral("height"), wh.at(1).toInt()}};

    // The window is made when it is first asked for: the icon alone stays small.
    QQmlApplicationEngine engine;
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app, [] { QCoreApplication::exit(1); }, Qt::QueuedConnection);
    const auto window = [&engine] { return qobject_cast<QQuickWindow *>(engine.rootObjects().value(0)); };
    const auto leaveIfUnused = [&] {
        if (!notifier->iconShown() && !(window() && window()->isVisible()))
            QCoreApplication::quit();
    };
    const auto open = [&] {
        if (!window()) {
            engine.setInitialProperties(start);
            engine.loadFromModule("Nuke.UpdateNotifier", "Main");
            if (window())
                QObject::connect(window(), &QWindow::visibleChanged, &app, leaveIfUnused, Qt::QueuedConnection);
        }
        if (window()) {
            window()->show();
            window()->raise();
            window()->requestActivate();
        }
    };
    QObject::connect(notifier, &Notifier::openRequested, &app, open, Qt::QueuedConnection);
    QObject::connect(notifier, &Notifier::iconShownChanged, &app, leaveIfUnused, Qt::QueuedConnection);

    if (args.isSet(tray) || QFile::exists(Notifier::autostartPath()))
        notifier->showIcon();
    if (!args.isSet(tray))
        open();
    return app.exec();
}
