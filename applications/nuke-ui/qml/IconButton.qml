// Nuke.Ui. MIT.
import QtQuick
import QtQuick.Templates as T

// A square button with only an icon. `text` is its tool tip and its name for
// screen readers, so always set it. `busy` shows a spinner in its place.
T.Button {
    id: control
    property string iconName
    property color ink: Theme.text
    property color hoverColor: Theme.cardHover
    property bool busy: false

    implicitWidth: 36
    implicitHeight: 36
    opacity: enabled ? 1 : 0.45
    hoverEnabled: true
    Accessible.name: text

    contentItem: Item {
        AppIcon {
            anchors.centerIn: parent
            visible: !control.busy
            name: control.iconName
            color: control.ink
        }
        BusySpinner {
            anchors.centerIn: parent
            size: 18
            running: control.busy
        }
    }
    background: Rectangle {
        radius: Theme.radiusControl
        color: control.down ? Theme.border : control.hovered ? control.hoverColor : Qt.alpha(control.hoverColor, 0)
        Behavior on color { ColorAnimation { duration: Theme.motionFast } }
        FocusRing { visible: control.visualFocus; anchors.margins: -2; radius: Theme.radiusControl + 2 }
    }
    Tip { text: control.text; visible: control.hovered && control.text !== "" }
}
