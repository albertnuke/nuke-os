// Nuke System Monitor: a bar that fills up, and turns warm when nearly full. MIT.
import QtQuick
import Nuke.Ui

Rectangle {
    id: root
    property real value   // 0 to 1
    property color fill: Theme.accent
    property bool warn: true
    implicitWidth: 120
    implicitHeight: 8
    radius: height / 2
    color: Theme.border
    Rectangle {
        width: root.value > 0 ? Math.max(height, parent.width * Math.min(1, root.value)) : 0
        height: parent.height
        radius: parent.radius
        color: !root.warn || root.value < 0.85 ? root.fill : root.value < 0.95 ? Theme.dataWarm : Theme.dataHot
        Behavior on width { NumberAnimation { duration: Theme.motionSlow; easing.type: Easing.OutCubic } }
    }
}
