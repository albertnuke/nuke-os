// Nuke Settings: the screens. MIT.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Nuke.Ui

SettingsPage {
    id: root
    intro: Application.screens.length === 1 ? qsTr("One screen is connected.") : qsTr("%1 screens are connected.").arg(Application.screens.length)
    Repeater {
        model: Application.screens.length
        Card {
            id: card
            required property int index
            readonly property var display: Application.screens[index]
            Layout.fillWidth: true
            padding: Theme.spaceXl
            RowLayout {
                anchors.fill: parent
                spacing: Theme.spaceXl
                // The screen in its own proportions, in the wallpaper's colours.
                Item {
                    Layout.preferredWidth: 168
                    Layout.preferredHeight: 112
                    Rectangle {
                        id: glass
                        readonly property real ratio: card.display ? card.display.width / Math.max(1, card.display.height) : 1.6
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: Math.min(168, 94 * ratio)
                        height: width / ratio
                        radius: 8
                        gradient: Gradient {
                            GradientStop { position: 0; color: Theme.heroDayTop }
                            GradientStop { position: 1; color: Theme.heroNightBottom }
                        }
                        border { width: 3; color: Theme.border }
                        AppText { anchors.centerIn: parent; role: "title"; color: Theme.heroInk; text: card.index + 1 }
                    }
                    Rectangle { anchors { top: glass.bottom; horizontalCenter: parent.horizontalCenter } width: 12; height: 10; color: Theme.border }
                    Rectangle { anchors { top: glass.bottom; topMargin: 10; horizontalCenter: parent.horizontalCenter } width: 56; height: 4; radius: 2; color: Theme.border }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spaceXs
                    AppText { Layout.fillWidth: true; role: "heading"; text: [card.display?.manufacturer, card.display?.model].filter(s => s).join(" ") || card.display?.name || qsTr("Screen") }
                    AppText { Layout.fillWidth: true; muted: true; text: qsTr("%1 × %2").arg(Math.round((card.display?.width ?? 0) * (card.display?.devicePixelRatio ?? 1))).arg(Math.round((card.display?.height ?? 0) * (card.display?.devicePixelRatio ?? 1))) }
                    AppText { Layout.fillWidth: true; muted: true; text: qsTr("Scale %1%  ·  %2").arg(Math.round((card.display?.devicePixelRatio ?? 1) * 100)).arg(card.display?.name ?? "") }
                }
            }
        }
    }
    Tools {
        tools: [
            { program: "nuke-displays", icon: "preferences-desktop-display", title: qsTr("Arrange displays"), text: qsTr("Position, resolution, refresh rate and scale") },
            { program: "lxqt-config-brightness", icon: "brightnesssettings", title: qsTr("Brightness"), text: qsTr("Brightness of the screen") }
        ]
    }
}
