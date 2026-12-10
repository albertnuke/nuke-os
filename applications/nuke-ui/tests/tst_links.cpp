// Nuke.Ui: which links are opened. Nothing leaves the test: it handles every
// scheme itself. MIT.
#include "links.h"
#include <QDesktopServices>
#include <QTest>
#include <QUrl>

class TestLinks : public QObject
{
    Q_OBJECT
    QList<QUrl> m_opened;
public Q_SLOTS:
    void take(const QUrl &url) { m_opened.append(url); }
private Q_SLOTS:
    void initTestCase()
    {
        for (const char *s : {"https", "mailto", "http", "file", "javascript", "data", "ftp", "smb", "qrc", "ssh", "vbscript", "x-scheme"})
            QDesktopServices::setUrlHandler(QLatin1String(s), this, "take");
    }
    void links_data()
    {
        QTest::addColumn<bool>("allowed");
        for (const char *good : {"https://open-meteo.com/", "HTTPS://example.com/a?b=c#d", "https://[::1]:8443/", "mailto:a@example.com",
                                 "mailto:a@example.com?subject=Hello%20there"})
            QTest::newRow(good) << true;
        for (const char *bad : {"", "http://example.com", "file:///etc/passwd", "FILE:///etc/passwd", "javascript:alert(1)", "data:text/html,x",
                                "ftp://example.com", "smb://host/share", "qrc:/x", "ssh://host", "vbscript:x", "x-scheme:y", "//example.com", "/etc/passwd",
                                "example.com", "../x", " https://example.com", "java\nscript:x", "https:", "https:///path", "https:example.com",
                                "https://good.example@evil.example/", "https://exa mple.com", "https://example.com/%zz", "mailto:", "mailto://host/x"})
            QTest::newRow(*bad ? bad : "empty") << false;
    }
    void links()
    {
        QFETCH(bool, allowed);
        const QString link = qstrcmp(QTest::currentDataTag(), "empty") == 0 ? QString() : QString::fromUtf8(QTest::currentDataTag());
        m_opened.clear();
        QCOMPARE(Links::allowed(link), allowed);
        QCOMPARE(Links::open(link), allowed);
        QCOMPARE(m_opened.size(), allowed ? 1 : 0);
    }
};
QTEST_MAIN(TestLinks)
#include "tst_links.moc"
