// Nuke.Ui. MIT.
import QtQuick
import QtQuick.Layouts

// A message across the top of a view. kind "info", "warning", "error",
// "offline" or "success"; an optional action button at the right.
Rectangle {
    id: root
    property string kind: "info"
    property string title
    property string text
    property string actionText
    signal action()
    readonly property color tone: kind === "error" ? Theme.dangerText : kind === "success" ? Theme.success
                                : kind === "info" ? Theme.link : Theme.warning

    implicitWidth: 480
    implicitHeight: row.implicitHeight + 2 * Theme.spaceM
    radius: Theme.radiusCard
    color: Theme.card
    Accessible.role: Accessible.AlertMessage
    Accessible.name: title + " " + text

    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: Qt.alpha(root.tone, 0.08)
        border.color: Qt.alpha(root.tone, 0.40)
    }
    RowLayout {
        id: row
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
        anchors.leftMargin: Theme.spaceL
        anchors.rightMargin: Theme.spaceM
        spacing: Theme.spaceM
        AppIcon {
            name: root.kind === "error" ? "dialog-error-symbolic" : root.kind === "offline" ? "network-offline-symbolic"
                : root.kind === "warning" ? "dialog-warning-symbolic"
                : root.kind === "success" ? "object-select-symbolic" : "dialog-information-symbolic"
            size: 20
            color: root.tone
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            AppText {
                Layout.fillWidth: true
                visible: text !== ""
                text: root.title
                font.weight: Font.DemiBold
                wrapMode: Text.Wrap
            }
            AppText {
                Layout.fillWidth: true
                visible: text !== ""
                text: root.text
                muted: root.title !== ""
                wrapMode: Text.Wrap
            }
        }
        PushButton {
            visible: root.actionText !== ""
            text: root.actionText
            onClicked: root.action()
        }
    }
}
