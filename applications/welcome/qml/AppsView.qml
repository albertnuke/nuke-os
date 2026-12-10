// Nuke Welcome: where apps come from, and one worth having. Installs nothing. MIT.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Nuke.Ui

ScrollPage {
    id: root
    maximumWidth: 760

    Card {
        Layout.fillWidth: true
        padding: Theme.spaceXl
        RowLayout {
            anchors.fill: parent
            spacing: Theme.spaceXl
            AppIcon { Layout.alignment: Qt.AlignTop; visible: root.width > 520; name: "system-software-install"; size: 72 }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.spaceS
                AppText { Layout.fillWidth: true; role: "title"; wrapMode: Text.Wrap; text: qsTr("Thousands of apps, one place") }
                AppText {
                    Layout.fillWidth: true
                    muted: true
                    wrapMode: Text.Wrap
                    lineHeight: 1.3
                    text: qsTr("Apps for Nuke OS come as Flatpaks from Flathub, a catalogue shared by many Linux systems. Each app brings what it needs and runs in a sandbox, apart from the system. Installing one needs no password.")
                }
                PushButton {
                    Layout.topMargin: Theme.spaceS
                    visible: Programs.has("nuke-software")
                    variant: "primary"
                    text: qsTr("Open Nuke Software")
                    onClicked: Programs.start("nuke-software")
                }
            }
        }
    }

    SectionHeader { Layout.fillWidth: true; Layout.topMargin: Theme.spaceS; text: qsTr("Play music and films") }
    AppText {
        Layout.fillWidth: true
        Layout.topMargin: -Theme.spaceS
        muted: true
        wrapMode: Text.Wrap
        text: qsTr("Nuke OS comes without a media player, so you can pick your own. Search for one of these in Nuke Software, or copy its command into a terminal.")
    }
    Repeater {
        model: [
            { name: "VLC", text: qsTr("Plays almost everything: files, discs and streams."), id: "org.videolan.VLC" },
            { name: "Celluloid", text: qsTr("A simple, light player for films, built on mpv."), id: "io.github.celluloid_player.Celluloid" }
        ]
        Card {
            id: player
            required property var modelData
            Layout.fillWidth: true
            GridLayout {
                anchors.fill: parent
                columns: root.width < 640 ? 1 : 2
                columnSpacing: Theme.spaceL
                rowSpacing: Theme.spaceM
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spaceM
                    AppIcon { name: "applications-multimedia"; size: 44 }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        AppText { Layout.fillWidth: true; role: "heading"; text: player.modelData.name }
                        AppText { Layout.fillWidth: true; role: "caption"; muted: true; wrapMode: Text.Wrap; text: player.modelData.text }
                    }
                }
                CommandLine {
                    Layout.fillWidth: root.width < 640
                    Layout.preferredWidth: 464
                    command: "nuke install " + player.modelData.id
                }
            }
        }
    }

    SectionHeader { Layout.fillWidth: true; Layout.topMargin: Theme.spaceS; text: qsTr("In a terminal") }
    Card {
        Layout.fillWidth: true
        ColumnLayout {
            anchors.fill: parent
            spacing: Theme.spaceM
            Repeater {
                model: [
                    { text: qsTr("Find an app"), command: "nuke search photo" },
                    { text: qsTr("Update every app"), command: "nuke update" }
                ]
                RowLayout {
                    id: example
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: Theme.spaceL
                    AppText { Layout.preferredWidth: 130; text: example.modelData.text }
                    CommandLine { Layout.fillWidth: true; command: example.modelData.command }
                }
            }
        }
    }
}
