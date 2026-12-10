// Nuke.Ui. MIT.
pragma ComponentBehavior: Bound
import QtQuick

// Eight dots that fade in turn; drawn only while running. With reduced motion
// the ring stands still.
Item {
    id: root
    property int size: 32
    property bool running: true
    property int step: 0

    implicitWidth: size
    implicitHeight: size
    visible: running
    Accessible.role: Accessible.Animation
    Accessible.name: qsTr("Working")

    Timer {
        interval: 100
        repeat: true
        running: root.running && root.visible && !Theme.reducedMotion
        onTriggered: root.step = (root.step + 1) % 8
    }
    Repeater {
        model: 8
        Rectangle {
            required property int index
            readonly property real angle: index * Math.PI / 4
            width: Math.max(2, root.size * 0.17)
            height: width
            radius: width / 2
            x: root.size / 2 + (root.size - width) / 2 * Math.sin(angle) - width / 2
            y: root.size / 2 - (root.size - width) / 2 * Math.cos(angle) - width / 2
            color: Theme.accentHover
            opacity: Theme.reducedMotion ? 0.7 : 1 - ((root.step - index + 8) % 8) * 0.115
        }
    }
}
