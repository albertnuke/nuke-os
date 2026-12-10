// Nuke.Ui. MIT.
import QtQuick
import QtQuick.Templates as T

// An on/off switch that acts at once, with its label at the left.
T.Switch {
    id: control
    implicitWidth: contentItem.implicitWidth + (text === "" ? 0 : Theme.spaceM) + 42
    implicitHeight: 32
    hoverEnabled: true
    opacity: enabled ? 1 : 0.45
    Accessible.name: text

    contentItem: AppText {
        rightPadding: control.text === "" ? 0 : Theme.spaceM + 42
        verticalAlignment: Text.AlignVCenter
        text: control.text
    }
    indicator: Rectangle {
        x: control.width - width
        anchors.verticalCenter: parent.verticalCenter
        width: 42
        height: 24
        radius: 12
        color: control.checked ? (control.hovered ? Theme.accentHover : Theme.accent) : Theme.field
        border.width: control.checked ? 0 : 1
        border.color: control.hovered ? Theme.text : Theme.textMuted
        Behavior on color { ColorAnimation { duration: Theme.motionNormal } }
        Rectangle {
            x: 4 + control.visualPosition * (parent.width - width - 8)
            anchors.verticalCenter: parent.verticalCenter
            width: 16
            height: 16
            radius: 8
            color: control.checked ? Theme.onAccent : Theme.textMuted
            Behavior on x { NumberAnimation { duration: Theme.motionNormal; easing.type: Easing.OutCubic } }
        }
        FocusRing { visible: control.visualFocus; targetRadius: 12 }
    }
}
