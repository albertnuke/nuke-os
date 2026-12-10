// Nuke Weather. MIT.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Templates as T
import Nuke.Ui

// The next hours side by side; scrolls with a drag, the bar, a sideways wheel
// or the arrow keys.
Card {
    id: root
    required property var hours
    readonly property int count: list.count

    padding: Theme.spaceS
    bottomPadding: Theme.spaceXs

    contentItem: ListView {
        id: list
        implicitHeight: 142
        orientation: ListView.Horizontal
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        activeFocusOnTab: true
        keyNavigationEnabled: false
        Keys.onLeftPressed: bar.decrease()
        Keys.onRightPressed: bar.increase()
        Accessible.role: Accessible.List
        Accessible.name: qsTr("Next 24 hours")
        model: root.hours
        T.ScrollBar.horizontal: ThinScrollBar { id: bar; stepSize: 0.12 }

        delegate: Rectangle {
            id: hour
            required property var modelData
            width: 68
            height: 128
            radius: Theme.radiusControl
            color: modelData.current ? Qt.alpha(Theme.accent, 0.18) : "transparent"
            Accessible.role: Accessible.ListItem
            Accessible.name: [modelData.time, modelData.temperature, modelData.condition, modelData.rainChance].join(", ")
            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 10
                spacing: 6
                AppText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    role: "caption"
                    muted: !hour.modelData.current
                    font.weight: hour.modelData.current ? Font.DemiBold : Font.Normal
                    text: hour.modelData.time
                }
                AppIcon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    size: 38
                    name: hour.modelData.icon
                    fallback: "qrc:/qt/qml/Nuke/Weather/icons/" + name + ".svg"
                }
                AppText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    role: "heading"
                    text: hour.modelData.temperature
                }
                AppText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    role: "caption"
                    color: hour.modelData.wet ? Theme.link : Theme.textMuted
                    text: hour.modelData.rainChance
                }
            }
        }
    }
    FocusRing { parent: root.background; visible: list.activeFocus; targetRadius: Theme.radiusCard }
}
