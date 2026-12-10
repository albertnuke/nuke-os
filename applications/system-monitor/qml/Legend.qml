// Nuke System Monitor: a coloured dot, what it stands for, and its value. MIT.
import QtQuick
import Nuke.Ui

Row {
    id: root
    property color color
    property string label
    property string value
    spacing: Theme.spaceS
    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 10; height: 10; radius: 5; color: root.color }
    AppText { anchors.verticalCenter: parent.verticalCenter; muted: true; text: root.label }
    AppText { anchors.verticalCenter: parent.verticalCenter; font.weight: Font.DemiBold; font.features: { "tnum": 1 } text: root.value }
}
