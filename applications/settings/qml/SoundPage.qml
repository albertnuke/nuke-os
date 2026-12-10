// Nuke Settings: sound and notifications. MIT.
import QtQuick
import QtQuick.Layouts
import Nuke.Ui

SettingsPage {
    intro: qsTr("The volume keys and the speaker in the dock change the volume at any time.")
    Tools {
        tools: [
            { program: "pavucontrol-qt", icon: "multimedia-volume-control", title: qsTr("Volume and devices"), text: qsTr("Speakers, microphones, and the volume of each app") },
            { program: "lxqt-config-notificationd", icon: "preferences-desktop-notification", title: qsTr("Notifications"), text: qsTr("Where they appear, for how long, and do not disturb") }
        ]
    }
    Card {
        Layout.fillWidth: true
        RowLayout {
            anchors.fill: parent
            spacing: Theme.spaceL
            AppIcon { name: "dialog-information-symbolic"; size: 20; color: Theme.link }
            AppText {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                lineHeight: 1.25
                muted: true
                text: qsTr("No sound? Open Volume and devices, choose the Output Devices tab and mark the right one as default.")
            }
        }
    }
}
