// Nuke.Ui. MIT.
import QtQuick
import QtQuick.Layouts

// The bar at the top of a window: optional back button, title and subtitle,
// actions at the right (its children).
Rectangle {
    id: root
    property string title
    property string subtitle
    property string iconName
    property bool backVisible: false
    default property alias actions: actionRow.data
    signal back()

    implicitWidth: 420
    implicitHeight: 60
    color: Theme.window

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: root.backVisible ? Theme.spaceM : Theme.spaceL
        anchors.rightMargin: Theme.spaceL
        spacing: Theme.spaceM
        IconButton {
            visible: root.backVisible
            iconName: "go-previous-symbolic"
            text: qsTr("Back")
            onClicked: root.back()
        }
        AppIcon {
            visible: root.iconName !== "" && !root.backVisible
            name: root.iconName
            size: 24
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            AppText {
                Layout.fillWidth: true
                role: "heading"
                text: root.title
                Accessible.role: Accessible.Heading
                Accessible.name: text
            }
            AppText {
                Layout.fillWidth: true
                visible: text !== ""
                role: "caption"
                muted: true
                text: root.subtitle
            }
        }
        RowLayout {
            id: actionRow
            spacing: Theme.spaceS
        }
    }
    Divider { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } }
}
