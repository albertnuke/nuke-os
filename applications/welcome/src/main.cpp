// Nuke Welcome: the first-login window of Nuke OS. MIT.
//
// Started from XDG autostart at login on the installed system only
// (nuke-welcome --first-run exits at once in the live session; elsewhere it
// is shown once per user, then only if "Show at every login" was ticked) and
// from the menu
// ("Welcome"). It offers the first steps: install (live system only), Wi-Fi,
// displays, apps, settings, and a short getting-started guide. Every button
// starts a program that is already in the image; buttons whose program is
// missing are left out. State: ~/.config/nukeos/welcome.conf.

#include <QtWidgets>
#include <QLocalServer>
#include <QLocalSocket>
#include <cstdio>
#include <cstring>
#include <functional>
#include <unistd.h>

// Palette "Ion" (branding/README.md): Slate cards on the Graphite window, an
// Ion Blue primary button and focus ring, 14 px radii.
static const char *STYLE = R"(
#title { font-size: 22pt; font-weight: 600; color: #E8ECF4; }
#subtitle, #hint { color: #9AA3B2; }
QPushButton#card, QPushButton#primary { text-align: left; border-radius: 14px; padding: 13px 16px; }
QPushButton#card { background: #252A33; color: #E8ECF4; border: 1px solid #2C313B; }
QPushButton#card:hover { background: #2C313B; }
QPushButton#card:focus { border-color: #1F6BFF; }
QPushButton#primary { background: #1F6BFF; color: #FFFFFF; border: 1px solid #1F6BFF; font-weight: 600; }
QPushButton#primary:hover, QPushButton#primary:focus { background: #3D82FF; border-color: #3D82FF; }
QPushButton#primary:pressed { background: #1A56D6; }
QTextBrowser { background: #15181F; color: #E8ECF4; border: 1px solid #2C313B; border-radius: 14px; padding: 10px; }
)";

static const QString GUIDE = QStringLiteral("/usr/share/doc/nukeos/GETTING-STARTED.md");
static const QString DOCS = QStringLiteral("/usr/share/doc/nukeos");

static QString settingsPath()
{
    return QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation)
        + QStringLiteral("/nukeos/welcome.conf");
}

static bool isLive()
{
    return QFileInfo::exists(QStringLiteral("/run/nukeos/live"));
}

// Single instance: the socket lives in the user's own runtime directory
// ($XDG_RUNTIME_DIR, else Qt's RuntimeLocation), never under a shared /tmp
// name another user could take. A directory that is not ours or is writable
// by others is not used; then there is simply no single-instance check.
static QString instanceSocketPath()
{
    const auto usable = [](const QString &dir) {
        const QFileInfo fi(dir);
        return !dir.isEmpty() && fi.isAbsolute() && fi.isDir() && fi.ownerId() == getuid()
            && !(fi.permissions() & (QFileDevice::WriteGroup | QFileDevice::WriteOther));
    };
    QString dir = qEnvironmentVariable("XDG_RUNTIME_DIR");
    if (!usable(dir))
        dir = QStandardPaths::writableLocation(QStandardPaths::RuntimeLocation);
    return usable(dir) ? dir + QStringLiteral("/nuke-welcome.socket") : QString();
}

// Returns false only when another instance answered (it raises its window).
// Any failure to listen is logged and the window is shown anyway.
static bool claimSingleInstance(QLocalServer &server, const QString &path)
{
    if (path.isEmpty()) {
        std::fputs("nuke-welcome: no private runtime directory, single-instance check skipped\n", stderr);
        return true;
    }
    {
        QLocalSocket probe;
        probe.connectToServer(path);
        if (probe.waitForConnected(300))
            return false;
    }
    server.setSocketOptions(QLocalServer::UserAccessOption);
    if (server.listen(path))
        return true;
    // Nobody answered the probe, so a socket file left there is stale.
    if (server.serverError() == QAbstractSocket::AddressInUseError && QLocalServer::removeServer(path)
        && server.listen(path))
        return true;
    std::fprintf(stderr, "nuke-welcome: cannot listen on %s: %s\n", qPrintable(path),
                 qPrintable(server.errorString()));
    return true;
}

static bool has(const QString &program)
{
    return !QStandardPaths::findExecutable(program).isEmpty();
}

static QString prettyName()
{
    QFile f(QStringLiteral("/etc/os-release"));
    if (f.open(QIODevice::ReadOnly | QIODevice::Text)) {
        while (!f.atEnd()) {
            const QString line = QString::fromUtf8(f.readLine()).trimmed();
            if (line.startsWith(QLatin1String("PRETTY_NAME="))) {
                QString v = line.mid(12);
                if (v.size() >= 2 && v.startsWith(QLatin1Char('"')) && v.endsWith(QLatin1Char('"')))
                    v = v.mid(1, v.size() - 2);
                if (!v.isEmpty())
                    return v;
            }
        }
    }
    return QStringLiteral("Nuke OS");
}

class Window : public QWidget
{
public:
    Window()
    {
        setWindowTitle(QStringLiteral("Welcome to Nuke OS"));
        setWindowIcon(QIcon::fromTheme(QStringLiteral("nukeos")));
        auto *root = new QVBoxLayout(this);
        root->setContentsMargins(28, 24, 28, 20);
        root->setSpacing(16);

        // Header: the mark, the greeting, what this system is.
        auto *head = new QHBoxLayout;
        head->setSpacing(16);
        auto *logo = new QLabel;
        logo->setPixmap(QIcon::fromTheme(QStringLiteral("nukeos")).pixmap(64, 64));
        logo->setAlignment(Qt::AlignTop);
        head->addWidget(logo);
        auto *titles = new QVBoxLayout;
        auto *title = new QLabel(QStringLiteral("Welcome to Nuke OS"));
        title->setObjectName(QStringLiteral("title"));
        auto *subtitle = new QLabel(isLive()
            ? QStringLiteral("%1, running live from the install medium. Look around: nothing is "
                             "written to this computer's disk until you install.").arg(prettyName())
            : QStringLiteral("%1. A few things you may want to set up first.").arg(prettyName()));
        subtitle->setObjectName(QStringLiteral("subtitle"));
        subtitle->setWordWrap(true);
        titles->addWidget(title);
        titles->addWidget(subtitle);
        head->addLayout(titles, 1);
        root->addLayout(head);

        // First steps, two per row.
        auto *grid = new QGridLayout;
        grid->setSpacing(10);
        int n = 0;
        auto add = [&](const QString &icon, const QString &label, const QString &detail, bool primary,
                       const std::function<void()> &action) {
            auto *b = new QPushButton(QIcon::fromTheme(icon), label + QLatin1Char('\n') + detail);
            b->setObjectName(primary ? QStringLiteral("primary") : QStringLiteral("card"));
            b->setIconSize(QSize(32, 32));
            b->setMinimumHeight(64);
            b->setSizePolicy(QSizePolicy::Expanding, QSizePolicy::Fixed);
            connect(b, &QPushButton::clicked, this, action);
            grid->addWidget(b, n / 2, n % 2);
            ++n;
        };
        auto run = [this](const QString &program) {
            return std::function<void()>([this, program] { launch(program); });
        };
        if (isLive() && has(QStringLiteral("nuke-installer")))
            add(QStringLiteral("nukeos"), QStringLiteral("Install Nuke OS"),
                QStringLiteral("Put the system on this computer"), true, run(QStringLiteral("nuke-installer")));
        if (has(QStringLiteral("nuke-wifi")))
            add(QStringLiteral("network-wireless"), QStringLiteral("Wi-Fi"),
                QStringLiteral("Join a wireless network"), false, run(QStringLiteral("nuke-wifi")));
        if (has(QStringLiteral("nuke-displays")))
            add(QStringLiteral("preferences-desktop-display"), QStringLiteral("Displays"),
                QStringLiteral("Screens, resolution and scale"), false, run(QStringLiteral("nuke-displays")));
        if (has(QStringLiteral("nuke-software")))
            add(QStringLiteral("system-software-install"), QStringLiteral("Software"),
                QStringLiteral("Install apps from Flathub"), false, run(QStringLiteral("nuke-software")));
        if (has(QStringLiteral("lxqt-config")))
            add(QStringLiteral("preferences-system"), QStringLiteral("Settings"),
                QStringLiteral("Appearance, keyboard, mouse, power"), false, run(QStringLiteral("lxqt-config")));
        if (QFileInfo::exists(GUIDE))
            add(QStringLiteral("help-contents"), QStringLiteral("Getting started"),
                QStringLiteral("Shortcuts and first steps"), false, [this] { showGuide(); });
        root->addLayout(grid);

        auto *hint = new QLabel(QStringLiteral(
            "Tip: press Super (the Windows key) for the menu, Super+E for files, "
            "Super+T for a terminal, Super+L to lock the screen."));
        hint->setObjectName(QStringLiteral("hint"));
        hint->setWordWrap(true);
        root->addWidget(hint);

        auto *bottom = new QHBoxLayout;
        m_again = new QCheckBox(QStringLiteral("Show this window at every login"));
        QSettings s(settingsPath(), QSettings::IniFormat);
        m_again->setChecked(s.value(QStringLiteral("showAtLogin"), false).toBool());
        // (The live system's home folder lives in memory: it starts fresh on
        // every boot, so the choice would not be kept.)
        m_again->setVisible(!isLive());
        bottom->addWidget(m_again);
        bottom->addStretch(1);
        auto *closeButton = new QPushButton(QStringLiteral("Close"));
        closeButton->setDefault(true);
        connect(closeButton, &QPushButton::clicked, this, &QWidget::close);
        bottom->addWidget(closeButton);
        root->addLayout(bottom);

        setMinimumWidth(600);
        resize(sizeHint().expandedTo(QSize(640, 0)));
    }

protected:
    void closeEvent(QCloseEvent *e) override
    {
        QDir().mkpath(QFileInfo(settingsPath()).absolutePath());
        QSettings s(settingsPath(), QSettings::IniFormat);
        s.setValue(QStringLiteral("shown"), true);
        s.setValue(QStringLiteral("showAtLogin"), m_again->isChecked());
        s.sync();
        if (s.status() != QSettings::NoError)
            std::fprintf(stderr, "nuke-welcome: could not save %s\n", qPrintable(settingsPath()));
        QWidget::closeEvent(e);
    }

private:
    void launch(const QString &program)
    {
        if (!QProcess::startDetached(program, QStringList()))
            QMessageBox::warning(this, windowTitle(), QStringLiteral("Could not start %1.").arg(program));
    }

    void showGuide()
    {
        QFile f(GUIDE);
        if (!f.open(QIODevice::ReadOnly | QIODevice::Text))
            return;
        auto *d = new QDialog(this);
        d->setAttribute(Qt::WA_DeleteOnClose);
        d->setWindowTitle(QStringLiteral("Getting started"));
        d->resize(680, 600);
        auto *l = new QVBoxLayout(d);
        auto *text = new QTextBrowser;
        text->setOpenExternalLinks(true);
        text->setMarkdown(QString::fromUtf8(f.readAll()));
        l->addWidget(text);
        auto *buttons = new QDialogButtonBox(QDialogButtonBox::Close);
        QPushButton *docs = buttons->addButton(QStringLiteral("All documents"), QDialogButtonBox::ActionRole);
        connect(docs, &QPushButton::clicked, d, [] { QDesktopServices::openUrl(QUrl::fromLocalFile(DOCS)); });
        connect(buttons, &QDialogButtonBox::rejected, d, &QDialog::reject);
        l->addWidget(buttons);
        d->show();
    }

    QCheckBox *m_again = nullptr;
};

int main(int argc, char **argv)
{
    // At login: only on the installed system (never in the live session;
    // Albert, 2026-12-02), and there only the first time (or when asked to).
    // From the menu it opens anywhere, the live system included.
    for (int i = 1; i < argc; ++i) {
        if (std::strcmp(argv[i], "--first-run") != 0)
            continue;
        if (isLive())
            return 0;
        QSettings s(settingsPath(), QSettings::IniFormat);
        if (s.value(QStringLiteral("shown"), false).toBool() && !s.value(QStringLiteral("showAtLogin"), false).toBool())
            return 0;
    }

    QApplication app(argc, argv);
    QApplication::setApplicationName(QStringLiteral("nuke-welcome"));
    QApplication::setApplicationDisplayName(QStringLiteral("Welcome"));
    QGuiApplication::setDesktopFileName(QStringLiteral("nuke-welcome"));
    // One window: a second start (the menu entry) raises it.
    QLocalServer server;
    if (!claimSingleInstance(server, instanceSocketPath()))
        return 0;
    app.setStyleSheet(QString::fromLatin1(STYLE));
    Window w;
    QObject::connect(&server, &QLocalServer::newConnection, &w, [&] {
        delete server.nextPendingConnection();
        w.show();
        w.raise();
        w.activateWindow();
    });
    w.show();
    return app.exec();
}
