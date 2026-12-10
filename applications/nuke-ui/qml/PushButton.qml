// Nuke.Ui. MIT.
import QtQuick
import QtQuick.Templates as T

// variant "primary" (one per view), "secondary", "flat" or "destructive".
T.Button {
    id: control
    property string variant: "secondary"
    property string iconName
    readonly property bool lit: hovered || visualFocus
    readonly property color ink: variant === "primary" ? Theme.accentInk
                               : variant === "destructive" ? Theme.dangerText : Theme.text

    implicitWidth: Math.max(88, contentItem.implicitWidth + leftPadding + rightPadding)
    implicitHeight: 36
    horizontalPadding: Theme.spaceL
    opacity: enabled ? 1 : 0.45
    hoverEnabled: true
    Accessible.name: text

    contentItem: Item {
        implicitWidth: row.implicitWidth
        implicitHeight: row.implicitHeight
        Row {
            id: row
            anchors.centerIn: parent
            spacing: Theme.spaceS
            AppIcon {
                anchors.verticalCenter: parent.verticalCenter
                visible: control.iconName !== ""
                name: control.iconName
                color: control.ink
            }
            AppText {
                anchors.verticalCenter: parent.verticalCenter
                text: control.text
                color: control.ink
                font.weight: control.variant === "flat" ? Font.Medium : Font.DemiBold
            }
        }
    }
    background: Rectangle {
        radius: Theme.radiusControl
        color: {
            if (control.variant === "primary")
                return control.down ? Theme.accentPressed : control.lit ? Theme.accentHover : Theme.accent
            if (control.variant === "destructive")
                return Qt.alpha(Theme.danger, control.down ? 0.30 : control.lit ? 0.22 : 0.12)
            if (control.variant === "flat")
                return control.down ? Theme.border : control.lit ? Theme.cardHover : Qt.alpha(Theme.cardHover, 0)
            return control.down ? Theme.border : control.lit ? Theme.cardHover : Theme.card
        }
        border.width: control.variant === "secondary" || control.variant === "destructive" ? 1 : 0
        border.color: control.variant === "destructive" ? Qt.alpha(Theme.danger, 0.55) : Theme.border
        Behavior on color { ColorAnimation { duration: Theme.motionFast } }
        FocusRing { visible: control.visualFocus }
    }
}
