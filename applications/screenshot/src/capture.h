// Nuke Screenshot: taking, keeping, saving and copying the picture. MIT.
#pragma once
#include <QImage>
#include <QObject>
#include <QProcess>
#include <QQuickImageProvider>
#include <QRect>
#include <QTimer>
#include <QVariantList>
#include <QtQml/qqmlregistration.h>
#include <functional>

// On Wayland the picture comes from grim, which speaks the compositor's
// capture protocols; on X11 from Qt itself. A part of the screen is cut from
// a still picture of each screen, so what is selected is what is kept.
class Capture : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(bool available READ available CONSTANT FINAL)
    Q_PROPERTY(bool windowsAvailable READ windowsAvailable NOTIFY windowsChanged FINAL)
    Q_PROPERTY(QVariantList windows READ windows NOTIFY windowsChanged FINAL)   // {id, title, app, icon}
    Q_PROPERTY(bool busy READ busy NOTIFY busyChanged FINAL)
    Q_PROPERTY(bool hasImage READ hasImage NOTIFY imageChanged FINAL)
    Q_PROPERTY(QSize size READ size NOTIFY imageChanged FINAL)
    Q_PROPERTY(QUrl source READ source NOTIFY imageChanged FINAL)
    Q_PROPERTY(QList<QUrl> stills READ stills NOTIFY stillsChanged FINAL)   // one per screen, while selecting
    Q_PROPERTY(QString savedPath READ savedPath NOTIFY savedPathChanged FINAL)
    Q_PROPERTY(QString error READ error NOTIFY errorChanged FINAL)
public:
    explicit Capture(QObject *parent = nullptr);
    bool available() const;
    bool windowsAvailable() const { return m_windowsAvailable; }
    QVariantList windows() const { return m_windows; }
    bool busy() const { return m_busy; }
    bool hasImage() const { return !m_image.isNull(); }
    QSize size() const { return m_image.size(); }
    QUrl source() const;
    QList<QUrl> stills() const;
    QString savedPath() const { return m_savedPath; }
    QString error() const { return m_error; }

    Q_INVOKABLE void refreshWindows();
    // Hide the app's own window first; waits `seconds` and a moment more.
    Q_INVOKABLE void takeScreen(int seconds);
    Q_INVOKABLE void takeWindow(const QString &id, int seconds);
    Q_INVOKABLE void takeStills(int seconds);
    // The rectangle is in fractions of the screen's size.
    Q_INVOKABLE void crop(int screen, const QRectF &part);
    Q_INVOKABLE void cancel();
    Q_INVOKABLE void discard();
    Q_INVOKABLE bool save();
    Q_INVOKABLE void copy();
    Q_INVOKABLE void showFolder();
    // After copy(): quits once another program owns the clipboard.
    Q_INVOKABLE void quitWhenPasted();

    static QImage picture(const QString &id);
    static QString fileName(const QString &folder, const QDateTime &when);
Q_SIGNALS:
    void windowsChanged();
    void busyChanged();
    void imageChanged();
    void stillsChanged();
    void savedPathChanged();
    void errorChanged();
    void taken();          // `source` is new
    void stillsReady();    // `stills` are new
    void failed();
private:
    void later(int seconds, const std::function<void()> &action);
    void grim(const QStringList &arguments, const std::function<void(const QImage &)> &done);
    void nextStill(int screen);
    void finish(const QImage &image);
    void fail(const QString &message);
    void setBusy(bool busy);
    void setError(const QString &error);
    void publish();

    bool m_wayland, m_windowsAvailable = false, m_busy = false;
    QVariantList m_windows;
    QImage m_image;
    QList<QImage> m_stills;
    QString m_savedPath, m_error;
    QTimer m_delay;
    int m_revision = 0;
};

// image://shot/current/<revision> and image://shot/<screen>/<revision>
class ShotProvider : public QQuickImageProvider
{
public:
    ShotProvider() : QQuickImageProvider(QQuickImageProvider::Image) { }
    QImage requestImage(const QString &id, QSize *size, const QSize &requested) override;
};
