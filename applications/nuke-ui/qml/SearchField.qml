// Nuke.Ui. MIT.
import QtQuick

// A text field with a magnifier and a clear button; Escape clears it.
InputField {
    id: control
    property bool busy: false

    leftPadding: 40
    rightPadding: 40
    inputMethodHints: Qt.ImhNoPredictiveText
    Keys.onEscapePressed: event => {
        event.accepted = length > 0
        clear()
    }

    AppIcon {
        x: Theme.spaceM
        anchors.verticalCenter: parent.verticalCenter
        name: "edit-find-symbolic"
        color: control.activeFocus ? Theme.text : Theme.textMuted
    }
    BusySpinner {
        anchors { right: parent.right; rightMargin: Theme.spaceM; verticalCenter: parent.verticalCenter }
        size: 16
        running: control.busy
    }
    IconButton {
        anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
        width: 30
        height: 30
        visible: control.length > 0 && !control.busy
        focusPolicy: Qt.NoFocus
        iconName: "window-close-symbolic"
        ink: Theme.textMuted
        text: qsTr("Clear")
        onClicked: {
            control.clear()
            control.forceActiveFocus()
        }
    }
}
