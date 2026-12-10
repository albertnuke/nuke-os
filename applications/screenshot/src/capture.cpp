// Nuke Screenshot: taking, keeping, saving and copying the picture. MIT.
#include "capture.h"
#include "toplevels.h"
#include <QClipboard>
#include <QDateTime>
#include <QDesktopServices>
#include <QDir>
#include <QGuiApplication>
#include <QHash>
#include <QMutex>
#include <QPainter>
#include <QSaveFile>
#include <QScreen>
#include <QSettings>
#include <QStandardPaths>

// Long enough for the compositor to take our window off the screen.
static constexpr int SettleMs = 300;

// What the image provider may be asked for, from Qt Quick's loader thread.
static QMutex picturesLock;
static QHash<QString, QImage> pictures;

QImage Capture::picture(const QString &id)
{
    const QMutexLocker lock(&picturesLock);
    return pictures.value(id.section(QLatin1Char('/'), 0, 0));
}

QImage ShotProvider::requestImage(const QString &id, QSize *size, const QSize &requested)
{
    const QImage image = Capture::picture(id);
    if (size)
        *size = image.size();
    return requested.isValid() && !image.isNull()
        ? image.scaled(requested, Qt::KeepAspectRatio, Qt::SmoothTransformation) : image;
}

Capture::Capture(QObject *parent)
    : QObject(parent), m_wayland(QGuiApplication::platformName().startsWith(QLatin1String("wayland")))
{
    m_delay.setSingleShot(true);
    refreshWindows();
}

bool Capture::available() const
{
    return !m_wayland || !QStandardPaths::findExecutable(QStringLiteral("grim")).isEmpty();
}

// The name and icon of an app, from its desktop file.
static QPair<QString, QString> appDetails(const QString &appId)
{
    const QString file = QStandardPaths::locate(QStandardPaths::ApplicationsLocation, appId + QStringLiteral(".desktop"));
    if (file.isEmpty())
        return {appId, appId};
    QSettings entry(file, QSettings::IniFormat);
    entry.beginGroup(QStringLiteral("Desktop Entry"));
    return {entry.value(QStringLiteral("Name"), appId).toString(), entry.value(QStringLiteral("Icon"), appId).toString()};
}

void Capture::refreshWindows()
{
    m_windows.clear();
    m_windowsAvailable = false;
    if (m_wayland && available()) {
        const QList<Toplevel> toplevels = listToplevels(&m_windowsAvailable);
        for (const Toplevel &t : toplevels) {
            if (t.appId == QGuiApplication::desktopFileName())
                continue;
            const auto [name, icon] = appDetails(t.appId);
            m_windows.append(QVariantMap{{QStringLiteral("id"), t.id},
                                         {QStringLiteral("title"), t.title.isEmpty() ? name : t.title},
                                         {QStringLiteral("app"), name},
                                         {QStringLiteral("icon"), icon}});
        }
    }
    Q_EMIT windowsChanged();
}

void Capture::later(int seconds, const std::function<void()> &action)
{
    setError(QString());
    setBusy(true);
    m_delay.disconnect();
    m_delay.callOnTimeout(this, action);
    m_delay.start(seconds * 1000 + SettleMs);
}

void Capture::grim(const QStringList &arguments, const std::function<void(const QImage &)> &done)
{
    auto *process = new QProcess(this);
    auto *limit = new QTimer(process);
    limit->setSingleShot(true);
    connect(limit, &QTimer::timeout, process, &QProcess::kill);
    const auto finished = [this, process, done](bool ok) {
        process->disconnect(this);
        process->deleteLater();
        const QImage image = ok ? QImage::fromData(process->readAllStandardOutput()) : QImage();
        if (image.isNull()) {
            const QString why = QString::fromUtf8(process->readAllStandardError()).trimmed().section(QLatin1Char('\n'), -1);
            fail(why.isEmpty() ? tr("The screen could not be captured.") : tr("The screen could not be captured (%1).").arg(why));
        } else {
            done(image);
        }
    };
    connect(process, &QProcess::finished, this, [finished](int code, QProcess::ExitStatus status) {
        finished(status == QProcess::NormalExit && code == 0);
    });
    connect(process, &QProcess::errorOccurred, this, [finished](QProcess::ProcessError e) {
        if (e == QProcess::FailedToStart)
            finished(false);
    });
    limit->start(10000);
    process->start(QStringLiteral("grim"), arguments);
}

void Capture::takeScreen(int seconds)
{
    later(seconds, [this] {
        if (m_wayland) {
            grim({QStringLiteral("-t"), QStringLiteral("ppm"), QStringLiteral("-")}, [this](const QImage &i) { finish(i); });
            return;
        }
        // X11: every screen at its place in the desktop.
        const QRect all = QGuiApplication::primaryScreen()->virtualGeometry();
        const qreal scale = qGuiApp->devicePixelRatio();
        QImage whole(all.size() * scale, QImage::Format_RGB32);
        whole.fill(Qt::black);
        QPainter painter(&whole);
        const QList<QScreen *> screens = QGuiApplication::screens();
        for (QScreen *screen : screens) {
            const QRect at = screen->geometry().translated(-all.topLeft());
            painter.drawImage(QRectF(QPointF(at.topLeft()) * scale, QSizeF(at.size()) * scale), screen->grabWindow(0).toImage());
        }
        painter.end();
        finish(whole);
    });
}

void Capture::takeWindow(const QString &id, int seconds)
{
    // PNG: a window's round corners are transparent.
    later(seconds, [this, id] {
        grim({QStringLiteral("-l"), QStringLiteral("1"), QStringLiteral("-T"), id, QStringLiteral("-")},
             [this](const QImage &i) { finish(i); });
    });
}

void Capture::takeStills(int seconds)
{
    m_stills.clear();
    later(seconds, [this] { nextStill(0); });
}

void Capture::nextStill(int index)
{
    const QList<QScreen *> screens = QGuiApplication::screens();
    if (index >= screens.size()) {
        setBusy(false);
        publish();
        Q_EMIT stillsChanged();
        Q_EMIT stillsReady();
        return;
    }
    const auto add = [this, index](const QImage &image) {
        m_stills.append(image);
        nextStill(index + 1);
    };
    if (m_wayland)
        grim({QStringLiteral("-t"), QStringLiteral("ppm"), QStringLiteral("-o"), screens.at(index)->name(), QStringLiteral("-")}, add);
    else
        add(screens.at(index)->grabWindow(0).toImage());
}

void Capture::crop(int screen, const QRectF &part)
{
    const QImage still = m_stills.value(screen);
    const QRect pixels = QRectF(part.x() * still.width(), part.y() * still.height(),
                                part.width() * still.width(), part.height() * still.height())
                             .toAlignedRect().intersected(still.rect());
    m_stills.clear();
    Q_EMIT stillsChanged();
    if (pixels.isEmpty())
        fail(tr("Nothing was selected."));
    else
        finish(still.copy(pixels));
}

void Capture::cancel()
{
    m_delay.stop();
    m_stills.clear();
    setBusy(false);
    publish();
    Q_EMIT stillsChanged();
}

void Capture::finish(const QImage &image)
{
    m_image = image;
    m_image.setDevicePixelRatio(1);
    m_savedPath.clear();
    setBusy(false);
    publish();
    Q_EMIT savedPathChanged();
    Q_EMIT imageChanged();
    Q_EMIT taken();
}

void Capture::discard()
{
    m_image = QImage();
    m_savedPath.clear();
    setError(QString());
    publish();
    Q_EMIT savedPathChanged();
    Q_EMIT imageChanged();
}

void Capture::publish()
{
    const QMutexLocker lock(&picturesLock);
    pictures.clear();
    pictures.insert(QStringLiteral("current"), m_image);
    for (int i = 0; i < m_stills.size(); ++i)
        pictures.insert(QString::number(i), m_stills.at(i));
    ++m_revision;
}

QUrl Capture::source() const
{
    return hasImage() ? QUrl(QStringLiteral("image://shot/current/%1").arg(m_revision)) : QUrl();
}

QList<QUrl> Capture::stills() const
{
    QList<QUrl> urls;
    for (int i = 0; i < m_stills.size(); ++i)
        urls.append(QUrl(QStringLiteral("image://shot/%1/%2").arg(i).arg(m_revision)));
    return urls;
}

// "Screenshot 2026-12-10 14-05-09.png", with " (2)" if that is taken.
QString Capture::fileName(const QString &folder, const QDateTime &when)
{
    const QString base = QStringLiteral("%1/Screenshot %2").arg(folder, when.toString(QStringLiteral("yyyy-MM-dd HH-mm-ss")));
    QString path = base + QStringLiteral(".png");
    for (int n = 2; QFileInfo::exists(path); ++n)
        path = QStringLiteral("%1 (%2).png").arg(base).arg(n);
    return path;
}

bool Capture::save()
{
    const QString folder = QStandardPaths::writableLocation(QStandardPaths::PicturesLocation) + QStringLiteral("/Screenshots");
    QDir().mkpath(folder);
    QSaveFile file(fileName(folder, QDateTime::currentDateTime()));
    if (!hasImage() || !file.open(QIODevice::WriteOnly) || !m_image.save(&file, "PNG") || !file.commit()) {
        setError(tr("Could not save to %1: %2.").arg(folder, file.errorString()));
        return false;
    }
    setError(QString());
    m_savedPath = file.fileName();
    Q_EMIT savedPathChanged();
    return true;
}

void Capture::copy()
{
    QGuiApplication::clipboard()->setImage(m_image);
}

void Capture::quitWhenPasted()
{
    // A clipboard lives in the program that filled it: stay, without a
    // window, until something else is copied.
    QClipboard *clipboard = QGuiApplication::clipboard();
    connect(clipboard, &QClipboard::dataChanged, this, [clipboard] {
        if (!clipboard->ownsClipboard())
            QCoreApplication::quit();
    });
}

void Capture::showFolder()
{
    QDesktopServices::openUrl(QUrl::fromLocalFile(QFileInfo(m_savedPath).absolutePath()));
}

void Capture::fail(const QString &message)
{
    m_stills.clear();
    setBusy(false);
    setError(message);
    Q_EMIT stillsChanged();
    Q_EMIT failed();
}

void Capture::setBusy(bool busy)
{
    if (busy == m_busy)
        return;
    m_busy = busy;
    Q_EMIT busyChanged();
}

void Capture::setError(const QString &error)
{
    if (error == m_error)
        return;
    m_error = error;
    Q_EMIT errorChanged();
}
