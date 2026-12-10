// Nuke Weather: where requests go and how much is accepted, with a server on
// this computer. MIT.
#include "../src/apibase.h"
#include "../src/weather.h"
#include <QStandardPaths>
#include <QTcpServer>
#include <QTcpSocket>
#include <QTest>

class TestWeather : public QObject
{
    Q_OBJECT
    QTcpServer m_server;
    QByteArray m_answer;
    int m_requests = 0;

    static QByteArray http(const QByteArray &body, const QByteArray &head = {})
    {
        return "HTTP/1.1 200 OK\r\nConnection: close\r\n" + head + "\r\n" + body;
    }
    static QByteArray found(int padding)
    {
        return "{\"results\":[{\"name\":\"Paris\",\"latitude\":48.85,\"longitude\":2.35}],\"x\":\"" + QByteArray(padding, 'x') + "\"}";
    }
    QString search(Weather &w)
    {
        w.search("Paris", true);
        return QTest::qWaitFor([&w] { return w.searchState() != "busy"; }, 10000) ? w.searchState() : QString("no answer");
    }
private slots:
    void initTestCase()
    {
        QStandardPaths::setTestModeEnabled(true);
        QVERIFY(m_server.listen(QHostAddress::LocalHost));
        connect(&m_server, &QTcpServer::newConnection, this, [this] {
            QTcpSocket *s = m_server.nextPendingConnection();
            connect(s, &QTcpSocket::disconnected, s, &QObject::deleteLater);
            connect(s, &QTcpSocket::readyRead, this, [this, s] {
                if (!s->readAll().contains("\r\n\r\n"))
                    return;
                ++m_requests;
                s->write(m_answer);
                s->disconnectFromHost();
            });
        });
        qputenv("NUKE_WEATHER_API_BASE", "http://127.0.0.1:" + QByteArray::number(m_server.serverPort()));
    }
    void base_data()
    {
        QTest::addColumn<QString>("value");
        QTest::addColumn<QString>("base");
        QTest::newRow("v4") << "http://127.0.0.1:9" << "http://127.0.0.1:9";
        QTest::newRow("v6") << "http://[::1]:8080/" << "http://[::1]:8080";
        QTest::newRow("name") << "https://localhost:8443" << "https://localhost:8443";
        for (const char *bad : {"", "http://example.com", "https://example.com", "http://192.168.1.2:80", "http://0.0.0.0:80", "http://127.0.0.1@example.com",
                                "http://127.0.0.1.example.com", "http://localhost.example.com", "http://me:pw@127.0.0.1", "file:///etc", "ftp://127.0.0.1",
                                "//127.0.0.1", "127.0.0.1:80", "http://127.0.0.1/?x=", "http://127.0.0.1#", "http://"})
            QTest::newRow(*bad ? bad : "empty") << bad << QString();
    }
    void base()
    {
        QFETCH(QString, value);
        QTEST(loopbackBase(value), "base");
    }
    void answerWithinTheLimit()
    {
        Weather w(nullptr, 4096);
        m_answer = http(found(1000));
        QCOMPARE(search(w), "results");
        QCOMPARE(w.results().size(), 1);
    }
    void tooLarge_data()
    {
        QTest::addColumn<QByteArray>("answer");
        const QByteArray once = found(5000), big = found(3000000);
        QTest::newRow("in one piece") << http(once, "Content-Length: " + QByteArray::number(once.size()) + "\r\n");
        QTest::newRow("length not given") << http(once);
        QTest::newRow("large") << http(big);
        // qCompress: four bytes of length, then a zlib stream, which is HTTP's "deflate"
        const QByteArray packed = qCompress(big, 9).mid(4);
        QVERIFY(packed.size() < 4096);
        QTest::newRow("small until unpacked") << http(packed, "Content-Encoding: deflate\r\nContent-Length: " + QByteArray::number(packed.size()) + "\r\n");
    }
    void tooLarge()
    {
        QFETCH(QByteArray, answer);
        Weather w(nullptr, 4096);
        m_answer = answer;
        QCOMPARE(search(w), "error");
        QVERIFY2(w.searchProblem().contains("far more"), qPrintable(w.searchProblem()));
        QVERIFY(w.results().isEmpty());
    }
    void noRedirectElsewhere()
    {
        QTcpServer other;   // another port is another origin
        QVERIFY(other.listen(QHostAddress::LocalHost));
        Weather w(nullptr, 4096);
        m_answer = "HTTP/1.1 302 Found\r\nConnection: close\r\nLocation: http://127.0.0.1:" + QByteArray::number(other.serverPort()) + "/\r\nContent-Length: 0\r\n\r\n";
        const int before = m_requests;
        QVERIFY(search(w) != "results");
        QCOMPARE(m_requests, before + 1);
        QVERIFY(!other.waitForNewConnection(200));
    }
};
QTEST_GUILESS_MAIN(TestWeather)
#include "tst_weather.moc"
