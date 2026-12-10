// Nuke Update Notifier: when a second start leaves and when it stays, on
// message buses of its own. MIT.
#include "instance.h"
#include <QFile>
#include <QProcess>
#include <QTemporaryDir>
#include <QTest>
#include <QThread>

static const QString NAME = QStringLiteral("org.nukeos.UpdateNotifier"), PATH = QStringLiteral("/org/nukeos/UpdateNotifier");

class Window : public QObject
{
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "org.nukeos.UpdateNotifier")
public:
    QAtomicInt opened;
public Q_SLOTS:
    Q_SCRIPTABLE void Open() { opened.ref(); }
};

class TestInstance : public QObject
{
    Q_OBJECT
    QTemporaryDir m_dir;
    QProcess m_bus;
    void startBus(const QByteArray &policy)
    {
        QFile conf(m_dir.filePath("bus.conf"));
        QVERIFY(conf.open(QIODevice::WriteOnly | QIODevice::Truncate));
        conf.write("<busconfig><type>session</type><listen>unix:tmpdir=" + m_dir.path().toUtf8() + "</listen>"
                   "<policy context=\"default\"><allow send_destination=\"*\"/><allow eavesdrop=\"false\"/>" + policy + "</policy></busconfig>");
        conf.close();
        m_bus.start("dbus-daemon", {"--nofork", "--print-address", "--config-file=" + conf.fileName()});
        QVERIFY(m_bus.waitForReadyRead(5000));
        m_address = QString::fromUtf8(m_bus.readLine()).trimmed();
    }
    QString m_address;
    QDBusConnection connection(const char *name) { return QDBusConnection::connectToBus(m_address, QLatin1String(name)); }
private slots:
    void cleanup()
    {
        for (const char *n : {"a", "b"})
            QDBusConnection::disconnectFromBus(QLatin1String(n));
        if (m_bus.state() != QProcess::NotRunning) {
            m_bus.terminate();   // the bus started above
            QVERIFY(m_bus.waitForFinished());
        }
    }
    void noBus()
    {
        QVERIFY(!handedOver(QDBusConnection(QStringLiteral("none")), NAME, PATH, true));
    }
    void nameRefused()
    {
        startBus("<deny own=\"*\"/>");
        QDBusConnection a = connection("a");
        QVERIFY(a.isConnected());
        QVERIFY(!handedOver(a, NAME, PATH, true));
        QVERIFY(!handedOver(a, NAME, PATH, false));   // --tray stays as well
    }
    void second()
    {
        startBus("<allow own=\"*\"/>");
        QDBusConnection a = connection("a"), b = connection("b");
        QVERIFY(!handedOver(a, NAME, PATH, true));   // the first one
        QVERIFY(!handedOver(b, NAME, PATH, true));   // has the name but no window: not lost
        QVERIFY(handedOver(b, NAME, PATH, false));

        QThread thread;   // the first one's event loop
        Window window;
        window.moveToThread(&thread);
        thread.start();
        QVERIFY(a.registerObject(PATH, &window, QDBusConnection::ExportScriptableSlots));
        const bool left = handedOver(b, NAME, PATH, true);
        a.unregisterObject(PATH);
        thread.quit();
        thread.wait();
        QVERIFY(left);
        QCOMPARE(window.opened.loadRelaxed(), 1);
    }
};
QTEST_GUILESS_MAIN(TestInstance)
#include "tst_instance.moc"
