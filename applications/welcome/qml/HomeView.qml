// Nuke Welcome: the hero and the first steps. MIT.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Nuke.Ui

ScrollPage {
    id: root
    required property Welcome welcome
    property string problem
    signal openPage(string page)
    signal run(string program)

    // Steps whose program is not installed are left out.
    readonly property var steps: [
        { run: "nuke-wifi", icon: "network-wireless", title: qsTr("Wi-Fi"), text: qsTr("Join a wireless network") },
        { run: "nuke-displays", icon: "preferences-desktop-display", title: qsTr("Displays"), text: qsTr("Screens, resolution and scale") },
        { page: "apps", icon: "applications-all", title: qsTr("Get apps"), text: qsTr("Where apps come from, and a media player") },
        { run: "nuke-software", icon: "system-software-install", title: qsTr("Software"), text: qsTr("Install apps from Flathub") },
        { run: Programs.has("nuke-settings") ? "nuke-settings" : "lxqt-config", icon: "preferences-system", title: qsTr("Settings"), text: qsTr("Appearance, sound, keyboard, power") },
        { page: "guide", icon: "preferences-desktop-keyboard-shortcuts", title: qsTr("Getting started"), text: qsTr("Shortcuts and first steps") }
    ].filter(s => s.run ? Programs.has(s.run) : s.page !== "guide" || welcome.guide.length > 0)

    BrandHero {
        Layout.fillWidth: true
        implicitHeight: 252
        title: qsTr("Welcome")
        text: root.welcome.live
            ? qsTr("%1, running live. Look around: nothing is written to this computer's disk until you install.").arg(OsInfo.prettyName)
            : qsTr("%1 is ready. Here are a few things you may want to set up first.").arg(OsInfo.prettyName)
        PushButton {
            visible: root.welcome.live && Programs.has("nuke-installer")
            variant: "primary"
            iconName: "nuke:save"
            text: qsTr("Install Nuke OS")
            onClicked: root.run("nuke-installer")
        }
    }

    Banner {
        Layout.fillWidth: true
        visible: root.problem !== ""
        kind: "error"
        title: qsTr("Could not start %1").arg(root.problem)
        text: qsTr("The program is missing or did not start.")
    }

    GridLayout {
        Layout.fillWidth: true
        columns: root.width < 600 ? 1 : root.width < 800 ? 2 : 3
        columnSpacing: Theme.spaceM
        rowSpacing: Theme.spaceM
        uniformCellWidths: true
        uniformCellHeights: true
        Repeater {
            model: root.steps
            ActionTile {
                required property var modelData
                Layout.fillWidth: true
                Layout.fillHeight: true
                iconSize: 44
                iconName: modelData.icon
                text: modelData.title
                subtitle: modelData.text
                onClicked: modelData.run ? root.run(modelData.run) : root.openPage(modelData.page)
            }
        }
    }

    Card {
        Layout.fillWidth: true
        padding: Theme.spaceL
        Flow {
            width: parent.width
            spacing: Theme.spaceXl
            Repeater {
                model: [
                    { keys: "Super", action: qsTr("menu") },
                    { keys: "Super+E", action: qsTr("files") },
                    { keys: "Super+T", action: qsTr("terminal") },
                    { keys: "Super+L", action: qsTr("lock") },
                    { keys: "Super+I", action: qsTr("settings") }
                ]
                Row {
                    id: hint
                    required property var modelData
                    spacing: Theme.spaceS
                    KeyCaps { text: hint.modelData.keys }
                    AppText { anchors.verticalCenter: parent.verticalCenter; muted: true; text: hint.modelData.action }
                }
            }
        }
    }
}
