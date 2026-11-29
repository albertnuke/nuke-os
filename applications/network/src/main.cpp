// Nuke Wi-Fi: choose and join Wi-Fi networks on the Nuke OS desktop. MIT.
//
// The panel's network applet (nm-tray) cannot open its network list on
// Wayland: a tray icon's click lands on the panel's surface, so the applet
// has no window to attach a pop-up to (upstream nm-tray issue 72). On Nuke OS
// a click on the applet opens this window instead (packages/patches). It talks
// to NetworkManager over D-Bus (NetworkManagerQt), so passwords never appear
// on a command line. Work and school networks (802.1X) and other advanced
// settings are left to nmtui ("Advanced...").

#include <QtWidgets>
#include <QLocalServer>
#include <QLocalSocket>
#include <QDBusPendingCallWatcher>
#include <QDBusPendingReply>
#include <QDBusObjectPath>
#include <NetworkManagerQt/Manager>
#include <NetworkManagerQt/WirelessDevice>
#include <NetworkManagerQt/WirelessNetwork>
#include <NetworkManagerQt/AccessPoint>
#include <NetworkManagerQt/ActiveConnection>
#include <NetworkManagerQt/Connection>
#include <NetworkManagerQt/Settings>
#include <NetworkManagerQt/ConnectionSettings>
#include <NetworkManagerQt/WirelessSetting>
#include <NetworkManagerQt/WirelessSecuritySetting>
#include <NetworkManagerQt/Utils>
#include <unistd.h>

namespace NM = NetworkManager;

static const char *STYLE = R"(
#title { font-size: 20pt; font-weight: 600; color: #E6EDF7; }
#status { color: #94A3B8; }
#status[error="true"] { color: #F87171; }
QListWidget { background: #070B14; border: 1px solid #1B2740; border-radius: 12px; padding: 4px; outline: 0; }
QListWidget::item { padding: 8px 6px; border-radius: 8px; }
QListWidget::item:selected { background: #0E7490; color: #FFFFFF; }
QPushButton#primary { background: #22D3EE; color: #03060C; border: none; border-radius: 8px;
  padding: 7px 22px; font-weight: 600; }
QPushButton#primary:disabled { background: #164E63; color: #94A3B8; }
)";

static QString advancedHint()
{
    return QStringLiteral("Work and school networks that ask for a user name, and other settings, are in Advanced.");
}

// Password entry with "Show password"; Enter connects.
static bool askPassword(QWidget *parent, const QString &ssid, QString *password, int minLength)
{
    QDialog d(parent);
    d.setWindowTitle(QStringLiteral("Wi-Fi password"));
    auto *v = new QVBoxLayout(&d);
    v->addWidget(new QLabel(QStringLiteral("Password for <b>%1</b>:").arg(ssid.toHtmlEscaped())));
    auto *edit = new QLineEdit;
    edit->setEchoMode(QLineEdit::Password);
    edit->setMinimumWidth(320);
    v->addWidget(edit);
    auto *show = new QCheckBox(QStringLiteral("Show password"));
    v->addWidget(show);
    auto *buttons = new QDialogButtonBox(QDialogButtonBox::Ok | QDialogButtonBox::Cancel);
    buttons->button(QDialogButtonBox::Ok)->setText(QStringLiteral("Connect"));
    buttons->button(QDialogButtonBox::Ok)->setEnabled(false);
    v->addWidget(buttons);
    QObject::connect(show, &QCheckBox::toggled, edit, [edit](bool on) {
        edit->setEchoMode(on ? QLineEdit::Normal : QLineEdit::Password);
    });
    QObject::connect(edit, &QLineEdit::textChanged, &d, [&](const QString &t) {
        buttons->button(QDialogButtonBox::Ok)->setEnabled(t.size() >= minLength);
    });
    QObject::connect(buttons, &QDialogButtonBox::accepted, &d, &QDialog::accept);
    QObject::connect(buttons, &QDialogButtonBox::rejected, &d, &QDialog::reject);
    edit->setFocus();
    if (d.exec() != QDialog::Accepted) return false;
    *password = edit->text();
    return true;
}

class Window : public QWidget
{
public:
    Window()
    {
        setWindowTitle(QStringLiteral("Wi-Fi"));
        setWindowIcon(QIcon::fromTheme(QStringLiteral("network-wireless")));
        resize(460, 560);
        auto *v = new QVBoxLayout(this);
        v->setContentsMargins(22, 18, 22, 16);
        v->setSpacing(10);
        auto *top = new QHBoxLayout;
        auto *title = new QLabel(QStringLiteral("Wi-Fi"));
        title->setObjectName(QStringLiteral("title"));
        radio = new QCheckBox(QStringLiteral("On"));
        top->addWidget(title);
        top->addStretch(1);
        top->addWidget(radio);
        v->addLayout(top);
        status = new QLabel;
        status->setObjectName(QStringLiteral("status"));
        status->setWordWrap(true);
        v->addWidget(status);
        list = new QListWidget;
        list->setIconSize(QSize(24, 24));
        v->addWidget(list, 1);
        auto *row = new QHBoxLayout;
        hiddenButton = new QPushButton(QStringLiteral("Hidden network…"));
        advancedButton = new QPushButton(QStringLiteral("Advanced…"));
        advancedButton->setToolTip(advancedHint());
        forgetButton = new QPushButton(QStringLiteral("Forget"));
        forgetButton->setToolTip(QStringLiteral("Delete the saved password and settings of this network"));
        connectButton = new QPushButton(QStringLiteral("Connect"));
        connectButton->setObjectName(QStringLiteral("primary"));
        row->addWidget(hiddenButton);
        row->addWidget(advancedButton);
        row->addStretch(1);
        row->addWidget(forgetButton);
        row->addWidget(connectButton);
        v->addLayout(row);

        connect(radio, &QCheckBox::toggled, this, [](bool on) { NM::setWirelessEnabled(on); });
        connect(list, &QListWidget::itemActivated, this, [this] { connectOrDisconnect(); });
        connect(list, &QListWidget::currentRowChanged, this, [this] { updateButtons(); });
        connect(connectButton, &QPushButton::clicked, this, [this] { connectOrDisconnect(); });
        connect(forgetButton, &QPushButton::clicked, this, [this] { forget(); });
        connect(hiddenButton, &QPushButton::clicked, this, [this] { hidden(); });
        connect(advancedButton, &QPushButton::clicked, this, [] {
            QProcess::startDetached(QStringLiteral("qterminal"), {QStringLiteral("-e"), QStringLiteral("nmtui")});
        });
        connect(NM::notifier(), &NM::Notifier::wirelessEnabledChanged, this, [this] { refreshSoon(); });
        connect(NM::notifier(), &NM::Notifier::wirelessHardwareEnabledChanged, this, [this] { refreshSoon(); });
        connect(NM::notifier(), &NM::Notifier::deviceAdded, this, [this] { findDevice(); });
        connect(NM::notifier(), &NM::Notifier::deviceRemoved, this, [this] { findDevice(); });
        refreshTimer.setSingleShot(true);
        refreshTimer.setInterval(400);
        connect(&refreshTimer, &QTimer::timeout, this, [this] { refresh(); });
        scanTimer.setInterval(15000);
        connect(&scanTimer, &QTimer::timeout, this, [this] { if (dev) dev->requestScan(); });
        scanTimer.start();
        findDevice();
    }

private:
    NM::WirelessDevice::Ptr dev;
    QCheckBox *radio;
    QLabel *status;
    QListWidget *list;
    QPushButton *hiddenButton, *advancedButton, *forgetButton, *connectButton;
    QTimer refreshTimer, scanTimer;
    QString pendingSsid, pendingNewConnection, message;
    bool messageIsError = false;

    void findDevice()
    {
        if (dev) dev->disconnect(this);
        dev.clear();
        // The first Wi-Fi adapter that is not sharing a hotspot (access point mode).
        for (const NM::Device::Ptr &d : NM::networkInterfaces()) {
            if (d->type() != NM::Device::Wifi) continue;
            NM::WirelessDevice::Ptr w = d.objectCast<NM::WirelessDevice>();
            if (w && w->mode() != NM::WirelessDevice::ApMode) { dev = w; break; }
        }
        if (dev) {
            connect(dev.data(), &NM::WirelessDevice::networkAppeared, this, [this] { refreshSoon(); });
            connect(dev.data(), &NM::WirelessDevice::networkDisappeared, this, [this] { refreshSoon(); });
            connect(dev.data(), &NM::WirelessDevice::activeAccessPointChanged, this, [this] { refreshSoon(); });
            connect(dev.data(), &NM::Device::stateChanged, this,
                    [this](NM::Device::State now, NM::Device::State, NM::Device::StateChangeReason why) { stateChanged(now, why); });
            dev->requestScan();
        }
        refresh();
    }

    void refreshSoon() { refreshTimer.start(); }

    NM::Connection::Ptr savedConnection(const QString &ssid) const
    {
        if (!dev) return {};
        for (const NM::Connection::Ptr &c : dev->availableConnections()) {
            auto w = c->settings()->setting(NM::Setting::Wireless).dynamicCast<NM::WirelessSetting>();
            if (w && w->ssid() == ssid.toUtf8()) return c;
        }
        return {};
    }

    QString activeSsid() const
    {
        if (!dev || dev->state() != NM::Device::Activated) return {};
        const NM::AccessPoint::Ptr ap = dev->activeAccessPoint();
        return ap ? ap->ssid() : QString();
    }

    void setMessage(const QString &text, bool error)
    {
        message = text;
        messageIsError = error;
        refreshSoon();
    }

    void refresh()
    {
        const bool hw = NM::isWirelessHardwareEnabled(), on = NM::isWirelessEnabled();
        radio->blockSignals(true);
        radio->setChecked(on);
        radio->setEnabled(dev && hw);
        radio->blockSignals(false);
        const QString selected = list->currentItem() ? list->currentItem()->data(Qt::UserRole).toString() : QString();
        list->clear();
        QString text;
        bool error = false;
        if (!dev) {
            text = QStringLiteral("No working Wi-Fi adapter was found. If this computer has Wi-Fi, its driver or firmware is missing: "
                                  "please report the output of \"lspci -nnk\" with the computer's make and model.");
            error = true;
        } else if (!hw) {
            text = QStringLiteral("Wi-Fi is switched off by a key or switch on the computer (often Fn plus a key with an antenna symbol).");
        } else if (!on) {
            text = QStringLiteral("Wi-Fi is off.");
        } else {
            const QString active = activeSsid();
            NM::WirelessNetwork::List nets = dev->networks();
            std::sort(nets.begin(), nets.end(), [&](const NM::WirelessNetwork::Ptr &a, const NM::WirelessNetwork::Ptr &b) {
                if ((a->ssid() == active) != (b->ssid() == active)) return a->ssid() == active;
                return a->signalStrength() > b->signalStrength();
            });
            for (const NM::WirelessNetwork::Ptr &n : nets) {
                if (n->ssid().isEmpty()) continue;           // hidden networks: "Hidden network..."
                const NM::AccessPoint::Ptr ap = n->referenceAccessPoint();
                const bool secured = ap && (ap->capabilities().testFlag(NM::AccessPoint::Privacy) || ap->wpaFlags().toInt() != 0
                                            || ap->rsnFlags().toInt() != 0);
                const int s = n->signalStrength();
                const char *level = s > 80 ? "excellent" : s > 55 ? "good" : s > 30 ? "ok" : s > 5 ? "weak" : "none";
                QStringList detail;
                if (n->ssid() == active) detail << QStringLiteral("Connected");
                else if (n->ssid() == pendingSsid) detail << QStringLiteral("Connecting…");
                detail << (secured ? QStringLiteral("Secured") : QStringLiteral("Open"));
                if (savedConnection(n->ssid())) detail << QStringLiteral("Saved");
                auto *item = new QListWidgetItem(QIcon::fromTheme(QStringLiteral("network-wireless-signal-%1").arg(QLatin1String(level)),
                                                                  QIcon::fromTheme(QStringLiteral("network-wireless"))),
                                                 n->ssid() + QStringLiteral("\n") + detail.join(QStringLiteral(" · ")));
                item->setData(Qt::UserRole, n->ssid());
                item->setData(Qt::UserRole + 1, ap ? ap->uni() : QString());
                list->addItem(item);
                if (n->ssid() == selected) list->setCurrentItem(item);
            }
            if (list->currentRow() < 0 && list->count() > 0) list->setCurrentRow(0);
            if (!message.isEmpty()) { text = message; error = messageIsError; }
            else if (!active.isEmpty()) text = QStringLiteral("Connected to %1.").arg(active);
            else if (!pendingSsid.isEmpty()) text = QStringLiteral("Connecting to %1…").arg(pendingSsid);
            else text = list->count() ? QStringLiteral("Choose a network.") : QStringLiteral("Looking for networks…");
        }
        status->setText(text);
        status->setProperty("error", error);
        status->style()->unpolish(status);
        status->style()->polish(status);
        hiddenButton->setEnabled(dev && on);
        updateButtons();
        if (!list->hasFocus() && list->count()) list->setFocus();
    }

    void updateButtons()
    {
        QListWidgetItem *item = list->currentItem();
        const QString ssid = item ? item->data(Qt::UserRole).toString() : QString();
        connectButton->setEnabled(item != nullptr);
        connectButton->setText(!ssid.isEmpty() && ssid == activeSsid() ? QStringLiteral("Disconnect") : QStringLiteral("Connect"));
        forgetButton->setEnabled(!ssid.isEmpty() && savedConnection(ssid));
    }

    void connectOrDisconnect()
    {
        QListWidgetItem *item = list->currentItem();
        if (!dev || !item) return;
        const QString ssid = item->data(Qt::UserRole).toString();
        const QString apUni = item->data(Qt::UserRole + 1).toString();
        if (ssid == activeSsid()) {
            dev->disconnectInterface();
            setMessage(QString(), false);
            return;
        }
        message.clear();
        if (NM::Connection::Ptr saved = savedConnection(ssid)) {
            activate(NM::activateConnection(saved->path(), dev->uni(), apUni), ssid, false);
            return;
        }
        const NM::AccessPoint::Ptr ap = dev->findAccessPoint(apUni);
        if (!ap) return;
        const NM::WirelessSecurityType type = NM::findBestWirelessSecurity(dev->wirelessCapabilities(), true, false,
                                                                           ap->capabilities(), ap->wpaFlags(), ap->rsnFlags());
        NM::ConnectionSettings::Ptr settings(new NM::ConnectionSettings(NM::ConnectionSettings::Wireless));
        settings->setId(ssid);
        settings->setUuid(NM::ConnectionSettings::createNewUuid());
        settings->setAutoconnect(true);
        auto wifi = settings->setting(NM::Setting::Wireless).dynamicCast<NM::WirelessSetting>();
        wifi->setInitialized(true);
        wifi->setSsid(ssid.toUtf8());
        wifi->setMode(NM::WirelessSetting::Infrastructure);
        auto sec = settings->setting(NM::Setting::WirelessSecurity).dynamicCast<NM::WirelessSecuritySetting>();
        switch (type) {
        case NM::NoneSecurity:
            break;
        case NM::OWE:
            wifi->setSecurity(QStringLiteral("802-11-wireless-security"));
            sec->setInitialized(true);
            sec->setKeyMgmt(NM::WirelessSecuritySetting::OWE);
            break;
        case NM::WpaPsk:
        case NM::Wpa2Psk:
        case NM::SAE: {
            QString password;
            if (!askPassword(this, ssid, &password, 8)) return;
            wifi->setSecurity(QStringLiteral("802-11-wireless-security"));
            sec->setInitialized(true);
            sec->setKeyMgmt(type == NM::SAE ? NM::WirelessSecuritySetting::SAE : NM::WirelessSecuritySetting::WpaPsk);
            sec->setPsk(password);
            break;
        }
        default:
            if (QMessageBox::question(this, QStringLiteral("Wi-Fi"),
                    QStringLiteral("%1 needs settings this window does not offer (for example a user name and certificate).\n\n"
                                   "Open Advanced network settings?").arg(ssid)) == QMessageBox::Yes)
                QProcess::startDetached(QStringLiteral("qterminal"), {QStringLiteral("-e"), QStringLiteral("nmtui-connect"), ssid});
            return;
        }
        activate(NM::addAndActivateConnection(settings->toMap(), dev->uni(), apUni), ssid, true);
    }

    template<typename Reply>
    void activate(Reply reply, const QString &ssid, bool isNew)
    {
        pendingSsid = ssid;
        pendingNewConnection.clear();
        refreshSoon();
        auto *watcher = new QDBusPendingCallWatcher(reply, this);
        connect(watcher, &QDBusPendingCallWatcher::finished, this, [this, ssid, isNew](QDBusPendingCallWatcher *w) {
            w->deleteLater();
            if (w->isError()) {
                pendingSsid.clear();
                setMessage(QStringLiteral("Could not connect to %1: %2").arg(ssid, w->error().message()), true);
                return;
            }
            if (isNew) {
                QDBusPendingReply<QDBusObjectPath, QDBusObjectPath> r = *w;
                pendingNewConnection = r.argumentAt<0>().path();
            }
        });
    }

    void stateChanged(NM::Device::State now, NM::Device::StateChangeReason why)
    {
        if (now == NM::Device::Activated) {
            pendingSsid.clear();
            pendingNewConnection.clear();
            message.clear();
        } else if (now == NM::Device::Failed && !pendingSsid.isEmpty()) {
            const bool secret = why == NM::Device::NoSecretsReason || why == NM::Device::AuthSupplicantDisconnectReason
                             || why == NM::Device::AuthSupplicantTimeoutReason || why == NM::Device::AuthSupplicantFailedReason;
            const bool address = why == NM::Device::DhcpFailedReason || why == NM::Device::DhcpStartFailedReason
                              || why == NM::Device::DhcpErrorReason || why == NM::Device::ConfigUnavailableReason;
            // A new connection whose password was refused is not kept, so trying
            // again asks for the password again. (Other failures keep it.)
            if (secret && !pendingNewConnection.isEmpty())
                if (NM::Connection::Ptr c = NM::findConnection(pendingNewConnection)) c->remove();
            const QString ssid = pendingSsid;
            pendingSsid.clear();
            pendingNewConnection.clear();
            setMessage(secret    ? QStringLiteral("Could not connect to %1. Check the password and try again.").arg(ssid)
                       : address ? QStringLiteral("Joined %1, but the network did not give this computer an address.").arg(ssid)
                                 : QStringLiteral("Could not connect to %1.").arg(ssid), true);
            return;
        }
        refreshSoon();
    }

    void forget()
    {
        QListWidgetItem *item = list->currentItem();
        if (!item) return;
        const QString ssid = item->data(Qt::UserRole).toString();
        if (NM::Connection::Ptr c = savedConnection(ssid)) {
            if (QMessageBox::question(this, QStringLiteral("Wi-Fi"),
                    QStringLiteral("Forget %1? Its saved password is deleted.").arg(ssid)) == QMessageBox::Yes)
                c->remove();
        }
        refreshSoon();
    }

    void hidden()
    {
        if (!dev) return;
        QDialog d(this);
        d.setWindowTitle(QStringLiteral("Hidden network"));
        auto *form = new QFormLayout(&d);
        auto *ssidEdit = new QLineEdit;
        auto *pwEdit = new QLineEdit;
        pwEdit->setEchoMode(QLineEdit::Password);
        pwEdit->setPlaceholderText(QStringLiteral("empty for an open network"));
        form->addRow(QStringLiteral("Network name"), ssidEdit);
        form->addRow(QStringLiteral("Password"), pwEdit);
        auto *buttons = new QDialogButtonBox(QDialogButtonBox::Ok | QDialogButtonBox::Cancel);
        buttons->button(QDialogButtonBox::Ok)->setText(QStringLiteral("Connect"));
        form->addRow(buttons);
        connect(buttons, &QDialogButtonBox::accepted, &d, &QDialog::accept);
        connect(buttons, &QDialogButtonBox::rejected, &d, &QDialog::reject);
        if (d.exec() != QDialog::Accepted || ssidEdit->text().isEmpty()) return;
        const QString ssid = ssidEdit->text();
        if (!pwEdit->text().isEmpty() && pwEdit->text().size() < 8) {
            setMessage(QStringLiteral("Wi-Fi passwords have at least 8 characters."), true);
            return;
        }
        NM::ConnectionSettings::Ptr settings(new NM::ConnectionSettings(NM::ConnectionSettings::Wireless));
        settings->setId(ssid);
        settings->setUuid(NM::ConnectionSettings::createNewUuid());
        settings->setAutoconnect(true);
        auto wifi = settings->setting(NM::Setting::Wireless).dynamicCast<NM::WirelessSetting>();
        wifi->setInitialized(true);
        wifi->setSsid(ssid.toUtf8());
        wifi->setMode(NM::WirelessSetting::Infrastructure);
        wifi->setHidden(true);
        if (!pwEdit->text().isEmpty()) {
            auto sec = settings->setting(NM::Setting::WirelessSecurity).dynamicCast<NM::WirelessSecuritySetting>();
            wifi->setSecurity(QStringLiteral("802-11-wireless-security"));
            sec->setInitialized(true);
            sec->setKeyMgmt(NM::WirelessSecuritySetting::WpaPsk);
            sec->setPsk(pwEdit->text());
        }
        message.clear();
        activate(NM::addAndActivateConnection(settings->toMap(), dev->uni(), QStringLiteral("/")), ssid, true);
    }
};

int main(int argc, char **argv)
{
    QApplication app(argc, argv);
    QApplication::setApplicationName(QStringLiteral("nuke-wifi"));
    QApplication::setApplicationDisplayName(QStringLiteral("Wi-Fi"));
    QGuiApplication::setDesktopFileName(QStringLiteral("nuke-wifi"));
    // One window: a second start (another click on the panel icon) raises it.
    const QString name = QStringLiteral("nuke-wifi-%1").arg(getuid());
    {
        QLocalSocket probe;
        probe.connectToServer(name);
        if (probe.waitForConnected(300)) return 0;
    }
    QLocalServer::removeServer(name);
    QLocalServer server;
    server.listen(name);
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
