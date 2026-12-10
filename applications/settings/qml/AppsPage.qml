// Nuke Settings: software, default apps, startup. MIT.
import QtQuick
import QtQuick.Layouts
import Nuke.Ui

SettingsPage {
    Tools {
        tools: [
            { program: "nuke-software", icon: "system-software-install", title: qsTr("Software"), text: qsTr("Install, update and remove apps") },
            { program: "lxqt-config-file-associations", icon: "preferences-desktop-filetype-association", title: qsTr("Default apps"), text: qsTr("Which app opens links, mail and each kind of file") },
            { program: "lxqt-config-session", icon: "preferences-system-session-services", title: qsTr("Startup"), text: qsTr("Apps that start when you log in") },
            { program: "nuke-system-monitor", icon: "nuke-system-monitor", title: qsTr("System Monitor"), text: qsTr("What is running, and what it uses") },
            { program: "nuke-welcome", icon: "nukeos", title: qsTr("Welcome Center"), text: qsTr("First steps, where to get apps, shortcuts") },
            { program: "lxqt-config", icon: "preferences-system", title: qsTr("LXQt settings"), text: qsTr("Every tool of the desktop, in one window") }
        ]
    }
}
