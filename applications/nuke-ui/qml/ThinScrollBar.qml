// Nuke.Ui. MIT.
import QtQuick
import QtQuick.Templates as T

// The scroll bar of every scrolling view: `T.ScrollBar.vertical: ThinScrollBar {}`.
T.ScrollBar {
    id: control
    implicitWidth: 10
    implicitHeight: 10
    padding: 2
    minimumSize: 0.08
    visible: policy !== T.ScrollBar.AlwaysOff && size < 1
    contentItem: Rectangle {
        implicitWidth: 6
        implicitHeight: 6
        radius: 3
        color: control.pressed ? Theme.accent : Theme.textMuted
        opacity: control.pressed ? 1 : control.hovered ? 0.8 : 0.4
        Behavior on opacity { NumberAnimation { duration: Theme.motionNormal } }
    }
}
