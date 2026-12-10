// Nuke.Ui. MIT.
import QtQuick
import QtQuick.Templates as T

// A raised surface. Put one item (usually a layout) in it.
T.Pane {
    id: control
    property color color: Theme.card

    implicitWidth: implicitContentWidth + leftPadding + rightPadding
    implicitHeight: implicitContentHeight + topPadding + bottomPadding
    padding: Theme.spaceL
    background: Rectangle {
        radius: Theme.radiusCard
        color: control.color
        border.color: Theme.border
    }
}
