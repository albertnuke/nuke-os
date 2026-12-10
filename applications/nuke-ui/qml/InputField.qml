// Nuke.Ui. MIT.
import QtQuick
import QtQuick.Templates as T

// A one-line text field. `error` turns the edge red (say why next to it).
T.TextField {
    id: control
    property bool error: false

    implicitWidth: 240
    implicitHeight: 38
    leftPadding: Theme.spaceM
    rightPadding: Theme.spaceM
    verticalAlignment: TextInput.AlignVCenter
    font: Theme.fontBody
    color: Theme.text
    placeholderTextColor: Theme.textMuted
    selectionColor: Theme.accent
    selectedTextColor: Theme.accentInk
    selectByMouse: true
    opacity: enabled ? 1 : 0.45
    hoverEnabled: true
    Accessible.name: placeholderText

    AppText {
        anchors.fill: parent
        anchors.leftMargin: control.leftPadding
        anchors.rightMargin: control.rightPadding
        verticalAlignment: Text.AlignVCenter
        visible: control.length === 0 && control.preeditText === ""
        text: control.placeholderText
        color: control.placeholderTextColor
    }
    background: Rectangle {
        radius: Theme.radiusControl
        color: Theme.field
        border.width: control.activeFocus || control.error ? 2 : 1
        border.color: control.error ? Theme.danger : control.activeFocus ? Theme.accent
                    : control.hovered ? Theme.textMuted : Theme.border
        Behavior on border.color { ColorAnimation { duration: Theme.motionFast } }
    }
}
