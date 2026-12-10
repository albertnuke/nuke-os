// Nuke.Ui. MIT.
import QtQuick
import QtQuick.Layouts

// A terminal command to read and copy. It is never run by the app.
Rectangle {
    id: root
    property string command
    property bool copied: false

    implicitWidth: 320
    implicitHeight: 44
    radius: Theme.radiusControl
    color: Theme.field
    border.color: Theme.border

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.spaceM
        anchors.rightMargin: 4
        spacing: Theme.spaceS
        AppText {
            text: "$"
            muted: true
            font.family: Theme.monoFamily
        }
        TextEdit {
            id: line
            Layout.fillWidth: true
            text: root.command
            readOnly: true
            selectByMouse: true
            clip: true
            color: Theme.text
            selectionColor: Theme.accent
            selectedTextColor: Theme.accentInk
            font.family: Theme.monoFamily
            font.pixelSize: 13
            Accessible.name: root.command
        }
        IconButton {
            iconName: root.copied ? "object-select-symbolic" : "edit-copy-symbolic"
            ink: root.copied ? Theme.success : Theme.textMuted
            text: root.copied ? qsTr("Copied") : qsTr("Copy")
            onClicked: {
                line.selectAll()
                line.copy()
                line.deselect()
                root.copied = true
                reset.restart()
            }
        }
    }
    Timer { id: reset; interval: 1600; onTriggered: root.copied = false }
}
