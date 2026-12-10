// Nuke.Ui. MIT.
pragma ComponentBehavior: Bound
import QtQuick

// A soft drop shadow for things that float (popups, tips). Put it behind a
// rounded surface; cards do not float and have none.
Item {
    id: root
    property real radius: Theme.radiusCard

    anchors.fill: parent
    Repeater {
        model: 6
        Rectangle {
            required property int index
            anchors.fill: parent
            anchors.margins: -2 * index
            anchors.topMargin: -2 * index + 4
            anchors.bottomMargin: -2 * index - 4
            radius: root.radius + 2 * index
            color: "black"
            opacity: Theme.dark ? 0.07 : 0.025
        }
    }
}
