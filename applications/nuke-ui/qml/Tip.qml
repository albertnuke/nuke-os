// Nuke.Ui. MIT.
import QtQuick
import QtQuick.Templates as T

// A tool tip: `Tip { text: ...; visible: control.hovered }` inside the control.
T.ToolTip {
    id: tip
    x: parent ? Math.round((parent.width - implicitWidth) / 2) : 0
    y: parent ? parent.height + 6 : 0
    implicitWidth: contentItem.implicitWidth + leftPadding + rightPadding
    implicitHeight: contentItem.implicitHeight + topPadding + bottomPadding
    margins: 6
    horizontalPadding: 10
    verticalPadding: 6
    delay: 600
    closePolicy: T.Popup.CloseOnEscape | T.Popup.CloseOnPressOutsideParent
    contentItem: AppText { role: "caption"; text: tip.text }
    background: Rectangle {
        radius: Theme.radiusControl
        color: Theme.card
        border.color: Theme.border
        Shadow { z: -1; radius: Theme.radiusControl }
    }
    enter: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.motionFast } }
    exit: Transition { NumberAnimation { property: "opacity"; from: 1; to: 0; duration: Theme.motionFast } }
}
