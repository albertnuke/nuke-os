// Nuke Settings: the people who use this computer. MIT.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Nuke.Ui

SettingsPage {
    id: root
    required property SystemInfo system
    Repeater {
        model: root.system.users
        Card {
            id: user
            required property var modelData
            Layout.fillWidth: true
            RowLayout {
                anchors.fill: parent
                spacing: Theme.spaceL
                Rectangle {
                    implicitWidth: 52
                    implicitHeight: 52
                    radius: 26
                    color: user.modelData.me ? Theme.accent : Theme.border
                    AppText { anchors.centerIn: parent; role: "title"; color: user.modelData.me ? Theme.accentInk : Theme.text; text: user.modelData.fullName.charAt(0).toUpperCase() }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    AppText { Layout.fillWidth: true; role: "heading"; textFormat: Text.PlainText; text: user.modelData.me ? qsTr("%1 (you)").arg(user.modelData.fullName) : user.modelData.fullName }
                    AppText { Layout.fillWidth: true; role: "caption"; muted: true; text: [user.modelData.name, user.modelData.admin ? qsTr("administrator") : "", user.modelData.home].filter(s => s).join("  ·  ") }
                }
                PushButton {
                    visible: user.modelData.me && Programs.has("qterminal")
                    text: qsTr("Change password")
                    onClicked: Programs.start("qterminal", ["-e", "sh", "-c", "passwd; echo; printf '%s' \"$0\"; read -r _", qsTr("Press Enter to close this window.")])
                }
            }
        }
    }
    SectionHeader { Layout.fillWidth: true; text: qsTr("Another person") }
    Card {
        Layout.fillWidth: true
        ColumnLayout {
            anchors.fill: parent
            spacing: Theme.spaceM
            AppText { Layout.fillWidth: true; muted: true; wrapMode: Text.Wrap; lineHeight: 1.25; text: qsTr("An administrator adds an account in a terminal, first the account and then its password. Put the new name in place of NAME.") }
            CommandLine { Layout.fillWidth: true; command: "sudo useradd -m NAME" }
            CommandLine { Layout.fillWidth: true; command: "sudo passwd NAME" }
        }
    }
}
