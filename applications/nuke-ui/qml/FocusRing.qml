// Nuke.Ui. MIT.
import QtQuick

// The Ion Blue keyboard focus ring, 2 px outside its parent.
Rectangle {
    property real targetRadius: Theme.radiusControl

    anchors.fill: parent
    anchors.margins: -4
    radius: targetRadius + 4
    color: "transparent"
    border.width: 2
    border.color: Theme.accent
}
