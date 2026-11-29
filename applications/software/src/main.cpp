// Nuke Software — the Nuke OS application store. Original work for Nuke OS, MIT.
//
// Applications are Flatpaks from Flathub, installed for the current user (no
// administrator password). The catalogue is Flathub's AppStream data, read
// with AppStreamQt; installing, removing and updating run the flatpak command.
// Nuke Software contacts Flathub only when it is opened (catalogue refresh) and
// when the user installs or updates something.
#include <QApplication>
#include <QDir>
#include <QFileInfo>
#include <QFrame>
#include <QHBoxLayout>
#include <QIcon>
#include <QLabel>
#include <QLineEdit>
#include <QListWidget>
#include <QMainWindow>
#include <QMessageBox>
#include <QPixmap>
#include <QProcess>
#include <QProgressBar>
#include <QPushButton>
#include <QScrollArea>
#include <QSet>
#include <QStackedWidget>
#include <QStandardPaths>
#include <QTimer>
#include <QVBoxLayout>

#include <AppStreamQt/bundle.h>
#include <AppStreamQt/component-box.h>
#include <AppStreamQt/component.h>
#include <AppStreamQt/icon.h>
#include <AppStreamQt/pool.h>

static const char *FLATHUB_FILE = "/usr/share/nukeos/flathub.flatpakrepo";

// A short, hand-picked first page (Flathub IDs).
static const QStringList FEATURED = {
    QStringLiteral("org.mozilla.firefox"),        QStringLiteral("org.libreoffice.LibreOffice"),
    QStringLiteral("org.videolan.VLC"),           QStringLiteral("org.mozilla.Thunderbird"),
    QStringLiteral("org.gimp.GIMP"),              QStringLiteral("org.kde.krita"),
    QStringLiteral("org.inkscape.Inkscape"),      QStringLiteral("com.obsproject.Studio"),
    QStringLiteral("com.valvesoftware.Steam"),    QStringLiteral("com.discordapp.Discord"),
    QStringLiteral("com.spotify.Client"),         QStringLiteral("org.signal.Signal"),
    QStringLiteral("org.telegram.desktop"),       QStringLiteral("com.visualstudio.code"),
    QStringLiteral("org.blender.Blender"),        QStringLiteral("org.chromium.Chromium"),
};

static const char *STYLE = R"(
QMainWindow, #page { background: #0B111D; }
#sidebar { background: #070B14; border: none; padding-top: 8px; outline: 0; }
#sidebar::item { color: #CBD5E1; padding: 10px 18px; margin: 2px 8px; border-radius: 8px; }
#sidebar::item:selected { background: #0E7490; color: #FFFFFF; }
#sidebar::item:hover:!selected { background: rgba(148,163,184,30); }
#brand { color: #E6EDF7; font-size: 17px; font-weight: 600; padding: 18px 18px 10px 18px; }
#search { background: #090E19; color: #E6EDF7; border: 1px solid #22304A; border-radius: 10px;
          padding: 9px 14px; font-size: 14px; }
#search:focus { border: 1px solid #22D3EE; }
#heading { color: #E6EDF7; font-size: 20px; font-weight: 600; }
#muted { color: #94A3B8; }
#card { background: #0E1524; border: 1px solid #1B2740; border-radius: 12px; }
#card:hover { border: 1px solid #22304A; }
#appName { color: #E6EDF7; font-size: 15px; font-weight: 600; }
#appSummary { color: #94A3B8; }
QPushButton#primary { background: #22D3EE; color: #03060C; border: none; border-radius: 8px;
                      padding: 7px 16px; font-weight: 600; }
QPushButton#primary:hover { background: #67E8F9; }
QPushButton#primary:disabled { background: #164E63; color: #94A3B8; }
QPushButton#secondary { background: transparent; color: #E6EDF7; border: 1px solid #22304A;
                        border-radius: 8px; padding: 7px 14px; }
QPushButton#secondary:hover { background: rgba(148,163,184,30); }
#statusBar { background: #070B14; border-top: 1px solid #1B2740; }
#statusText { color: #CBD5E1; }
QProgressBar { background: #121A2B; border: none; border-radius: 3px; max-height: 6px; }
QProgressBar::chunk { background: #22D3EE; border-radius: 3px; }
QScrollArea { border: none; background: transparent; }
)";

struct App {
    QString id;      // application ID, e.g. org.mozilla.firefox
    QString ref;     // flatpak ref, e.g. app/org.mozilla.firefox/x86_64/stable
    QString name, summary, iconPath;
};

class Store : public QMainWindow
{
public:
    Store()
    {
        setWindowTitle(QStringLiteral("Nuke Software"));
        setWindowIcon(QIcon::fromTheme(QStringLiteral("system-software-install")));
        resize(1040, 700);

        auto *central = new QWidget;
        auto *outer = new QVBoxLayout(central);
        outer->setContentsMargins(0, 0, 0, 0);
        outer->setSpacing(0);
        auto *body = new QHBoxLayout;
        body->setSpacing(0);

        // Sidebar.
        auto *side = new QWidget;
        side->setObjectName(QStringLiteral("sidebarBox"));
        side->setStyleSheet(QStringLiteral("#sidebarBox { background: #070B14; }"));
        side->setFixedWidth(210);
        auto *sideLay = new QVBoxLayout(side);
        sideLay->setContentsMargins(0, 0, 0, 0);
        auto *brand = new QLabel(QStringLiteral("Nuke Software"));
        brand->setObjectName(QStringLiteral("brand"));
        sideLay->addWidget(brand);
        m_sidebar = new QListWidget;
        m_sidebar->setObjectName(QStringLiteral("sidebar"));
        for (const auto &s : {QStringLiteral("Discover"), QStringLiteral("Installed"), QStringLiteral("Updates")})
            m_sidebar->addItem(s);
        sideLay->addWidget(m_sidebar, 1);
        auto *source = new QLabel(QStringLiteral("Apps from Flathub (flathub.org), installed for your account."));
        source->setObjectName(QStringLiteral("muted"));
        source->setWordWrap(true);
        source->setContentsMargins(18, 8, 12, 16);
        sideLay->addWidget(source);
        body->addWidget(side);

        // Pages.
        auto *main = new QWidget;
        main->setObjectName(QStringLiteral("page"));
        auto *mainLay = new QVBoxLayout(main);
        mainLay->setContentsMargins(28, 22, 28, 12);
        mainLay->setSpacing(14);
        m_search = new QLineEdit;
        m_search->setObjectName(QStringLiteral("search"));
        m_search->setPlaceholderText(QStringLiteral("Search applications"));
        m_search->setClearButtonEnabled(true);
        mainLay->addWidget(m_search);
        auto *headRow = new QHBoxLayout;
        m_heading = new QLabel;
        m_heading->setObjectName(QStringLiteral("heading"));
        headRow->addWidget(m_heading, 1);
        m_updateAll = new QPushButton(QStringLiteral("Update all"));
        m_updateAll->setObjectName(QStringLiteral("primary"));
        m_updateAll->hide();
        headRow->addWidget(m_updateAll);
        mainLay->addLayout(headRow);
        m_scroll = new QScrollArea;
        m_scroll->setWidgetResizable(true);
        mainLay->addWidget(m_scroll, 1);
        body->addWidget(main, 1);
        outer->addLayout(body, 1);

        // Status bar: what is running.
        auto *status = new QWidget;
        status->setObjectName(QStringLiteral("statusBar"));
        auto *statusLay = new QHBoxLayout(status);
        statusLay->setContentsMargins(18, 8, 18, 8);
        m_statusText = new QLabel(QStringLiteral("Ready"));
        m_statusText->setObjectName(QStringLiteral("statusText"));
        statusLay->addWidget(m_statusText, 1);
        m_progress = new QProgressBar;
        m_progress->setRange(0, 0);
        m_progress->setFixedWidth(180);
        m_progress->hide();
        statusLay->addWidget(m_progress);
        outer->addWidget(status);
        setCentralWidget(central);

        connect(m_sidebar, &QListWidget::currentRowChanged, this, [this](int) { showPage(); });
        auto *debounce = new QTimer(this);
        debounce->setSingleShot(true);
        debounce->setInterval(250);
        connect(m_search, &QLineEdit::textChanged, debounce, qOverload<>(&QTimer::start));
        connect(debounce, &QTimer::timeout, this, [this] {
            if (m_sidebar->currentRow() != 0) m_sidebar->setCurrentRow(0); else showPage();
        });
        connect(m_updateAll, &QPushButton::clicked, this, [this] {
            run({QStringLiteral("update"), QStringLiteral("--user"), QStringLiteral("-y"), QStringLiteral("--noninteractive")},
                QStringLiteral("Updating applications"));
        });

        m_sidebar->setCurrentRow(0);
        QTimer::singleShot(0, this, [this] { prepare(); });
    }

private:
    // First the Flathub remote and its catalogue, then the catalogue is read.
    void prepare()
    {
        busy(QStringLiteral("Getting the application catalogue from Flathub…"));
        auto *p = new QProcess(this);
        connect(p, &QProcess::finished, this, [this, p](int) {
            p->deleteLater();
            loadCatalogue();
        });
        // One shell line: add the remote from the copy shipped with Nuke OS,
        // then refresh the catalogue (a failure here leaves the old catalogue).
        p->start(QStringLiteral("sh"), {QStringLiteral("-c"),
            QStringLiteral("flatpak remote-add --user --if-not-exists --from flathub %1 && "
                           "flatpak update --user --appstream flathub").arg(QString::fromLatin1(FLATHUB_FILE))});
    }

    void loadCatalogue()
    {
        busy(QStringLiteral("Reading the catalogue…"));
        m_pool = new AppStream::Pool(this);
        m_pool->setFlags(AppStream::Pool::FlagLoadFlatpak);
        connect(m_pool, &AppStream::Pool::loadFinished, this, [this](bool ok) {
            if (!ok)
                qWarning("AppStream: %s", qPrintable(m_pool->lastError()));
            const auto comps = m_pool->componentsByKind(AppStream::Component::KindDesktopApp).toList();
            for (const auto &c : comps) {
                App a = toApp(c);
                if (!a.ref.isEmpty() && !m_apps.contains(a.id))
                    m_apps.insert(a.id, a);
            }
            refreshInstalled();
            idle(m_apps.isEmpty()
                 ? QStringLiteral("No catalogue: check the network connection, then reopen Nuke Software.")
                 : QStringLiteral("%1 applications available").arg(m_apps.size()));
        });
        m_pool->loadAsync();
    }

    App toApp(const AppStream::Component &c) const
    {
        App a;
        a.id = c.id();
        if (a.id.endsWith(QLatin1String(".desktop")))
            a.id.chop(8);
        a.name = c.name();
        a.summary = c.summary();
        for (const auto &b : c.bundles())
            if (b.kind() == AppStream::Bundle::KindFlatpak)
                a.ref = b.id();
        uint best = 0;
        for (const auto &i : c.icons()) {
            if (i.kind() == AppStream::Icon::KindCached && i.width() >= best && i.width() <= 128) {
                QString f = i.filename();
                if (f.isEmpty() || !QFileInfo::exists(f))
                    f = findCachedIcon(i.name(), i.width());
                if (!f.isEmpty()) { a.iconPath = f; best = i.width(); }
            }
        }
        return a;
    }

    static QString findCachedIcon(const QString &name, uint width)
    {
        const QString dataHome = QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation);
        for (const QString &base : {dataHome + QLatin1String("/flatpak/appstream/flathub/x86_64/active/icons"),
                                    QStringLiteral("/var/lib/flatpak/appstream/flathub/x86_64/active/icons")}) {
            const QString f = QStringLiteral("%1/%2x%2/%3").arg(base).arg(width).arg(name);
            if (QFileInfo::exists(f))
                return f;
        }
        return {};
    }

    // Installed applications (user and system installations).
    void refreshInstalled()
    {
        QProcess p;
        p.start(QStringLiteral("flatpak"), {QStringLiteral("list"), QStringLiteral("--app"),
                                            QStringLiteral("--columns=application")});
        p.waitForFinished(30000);
        m_installed.clear();
        for (const auto &l : QString::fromUtf8(p.readAllStandardOutput()).split(QLatin1Char('\n'), Qt::SkipEmptyParts))
            m_installed.insert(l.trimmed());
        showPage();
    }

    void showPage()
    {
        const int page = m_sidebar->currentRow();
        const QString term = m_search->text().trimmed();
        QList<App> list;
        m_updateAll->setVisible(page == 2);
        if (page == 0 && term.isEmpty()) {
            m_heading->setText(QStringLiteral("Featured"));
            for (const auto &id : FEATURED)
                if (m_apps.contains(id)) list << m_apps.value(id);
        } else if (page == 0) {
            m_heading->setText(QStringLiteral("Results for “%1”").arg(term));
            if (m_pool) {
                for (const auto &c : m_pool->search(term).toList()) {
                    App a = toApp(c);
                    if (!a.ref.isEmpty() && list.size() < 60) list << a;
                }
            }
        } else if (page == 1) {
            m_heading->setText(QStringLiteral("Installed"));
            for (const auto &id : m_installed) {
                if (m_apps.contains(id)) list << m_apps.value(id);
                else list << App{id, QString(), id, QString(), QString()};
            }
        } else {
            m_heading->setText(QStringLiteral("Updates"));
            for (const auto &id : m_installed)
                if (m_apps.contains(id)) list << m_apps.value(id);
        }
        populate(list, page == 0 && term.isEmpty() && m_apps.isEmpty()
                       ? QStringLiteral("The catalogue is loading…")
                       : QStringLiteral("Nothing here yet."));
    }

    void populate(const QList<App> &apps, const QString &emptyText)
    {
        auto *w = new QWidget;
        w->setObjectName(QStringLiteral("page"));
        auto *lay = new QVBoxLayout(w);
        lay->setContentsMargins(0, 0, 8, 0);
        lay->setSpacing(10);
        if (apps.isEmpty()) {
            auto *l = new QLabel(emptyText);
            l->setObjectName(QStringLiteral("muted"));
            lay->addWidget(l);
        }
        for (const auto &a : apps)
            lay->addWidget(card(a));
        lay->addStretch(1);
        m_scroll->setWidget(w);
    }

    QWidget *card(const App &a)
    {
        auto *f = new QFrame;
        f->setObjectName(QStringLiteral("card"));
        auto *lay = new QHBoxLayout(f);
        lay->setContentsMargins(14, 12, 14, 12);
        lay->setSpacing(14);
        auto *icon = new QLabel;
        QPixmap pm(a.iconPath);
        if (pm.isNull())
            pm = QIcon::fromTheme(QStringLiteral("application-x-executable")).pixmap(56, 56);
        icon->setPixmap(pm.scaled(56, 56, Qt::KeepAspectRatio, Qt::SmoothTransformation));
        icon->setFixedSize(56, 56);
        lay->addWidget(icon);
        auto *text = new QVBoxLayout;
        auto *name = new QLabel(a.name);
        name->setObjectName(QStringLiteral("appName"));
        auto *sum = new QLabel(a.summary);
        sum->setObjectName(QStringLiteral("appSummary"));
        sum->setWordWrap(true);
        text->addWidget(name);
        text->addWidget(sum);
        lay->addLayout(text, 1);
        const bool installed = m_installed.contains(a.id);
        if (installed) {
            auto *open = new QPushButton(QStringLiteral("Open"));
            open->setObjectName(QStringLiteral("primary"));
            connect(open, &QPushButton::clicked, this, [a] {
                QProcess::startDetached(QStringLiteral("flatpak"), {QStringLiteral("run"), a.id});
            });
            auto *remove = new QPushButton(QStringLiteral("Remove"));
            remove->setObjectName(QStringLiteral("secondary"));
            connect(remove, &QPushButton::clicked, this, [this, a] {
                if (QMessageBox::question(this, QStringLiteral("Remove %1?").arg(a.name),
                                          QStringLiteral("%1 and its settings in the app's own storage stay until "
                                                         "you remove them; the application itself is uninstalled.").arg(a.name))
                    == QMessageBox::Yes)
                    run({QStringLiteral("uninstall"), QStringLiteral("--user"), QStringLiteral("-y"),
                         QStringLiteral("--noninteractive"), a.id}, QStringLiteral("Removing %1").arg(a.name));
            });
            lay->addWidget(remove);
            lay->addWidget(open);
        } else {
            auto *inst = new QPushButton(QStringLiteral("Install"));
            inst->setObjectName(QStringLiteral("primary"));
            inst->setEnabled(!m_running);
            connect(inst, &QPushButton::clicked, this, [this, a] {
                run({QStringLiteral("install"), QStringLiteral("--user"), QStringLiteral("-y"),
                     QStringLiteral("--noninteractive"), QStringLiteral("flathub"), a.ref},
                    QStringLiteral("Installing %1").arg(a.name));
            });
            lay->addWidget(inst);
        }
        return f;
    }

    // Run one flatpak operation at a time and report how it went.
    void run(const QStringList &args, const QString &what)
    {
        if (m_running)
            return;
        m_running = true;
        busy(what + QStringLiteral("…"));
        showPage();
        auto *p = new QProcess(this);
        p->setProcessChannelMode(QProcess::MergedChannels);
        connect(p, &QProcess::finished, this, [this, p, what](int code, QProcess::ExitStatus st) {
            const QString out = QString::fromUtf8(p->readAll()).trimmed();
            p->deleteLater();
            m_running = false;
            if (st == QProcess::NormalExit && code == 0) {
                idle(what + QStringLiteral(": done"));
            } else {
                idle(what + QStringLiteral(": failed"));
                QMessageBox::warning(this, QStringLiteral("Nuke Software"),
                                     QStringLiteral("%1 failed.\n\n%2").arg(what, out.right(1200)));
            }
            refreshInstalled();
        });
        p->start(QStringLiteral("flatpak"), args);
    }

    void busy(const QString &s) { m_statusText->setText(s); m_progress->show(); }
    void idle(const QString &s) { m_statusText->setText(s); m_progress->hide(); }

    QListWidget *m_sidebar = nullptr;
    QLineEdit *m_search = nullptr;
    QLabel *m_heading = nullptr, *m_statusText = nullptr;
    QPushButton *m_updateAll = nullptr;
    QScrollArea *m_scroll = nullptr;
    QProgressBar *m_progress = nullptr;
    AppStream::Pool *m_pool = nullptr;
    QHash<QString, App> m_apps;
    QSet<QString> m_installed;
    bool m_running = false;
};

int main(int argc, char **argv)
{
    QApplication app(argc, argv);
    QApplication::setApplicationName(QStringLiteral("nuke-software"));
    QApplication::setApplicationDisplayName(QStringLiteral("Nuke Software"));
    QApplication::setDesktopFileName(QStringLiteral("nuke-software"));
    app.setStyleSheet(QString::fromLatin1(STYLE));
    Store w;
    w.show();
    return app.exec();
}
