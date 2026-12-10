// Nuke.Ui. MIT.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T

// A question or a short form over the window. Escape and Cancel close it;
// `accepted` is sent by the action button. Fields are its children.
T.Popup {
    id: sheet
    property string title
    property string text
    property string actionText
    property string cancelText: qsTr("Cancel")
    property bool destructive: false
    property bool actionEnabled: true
    property bool closeOnAccept: true
    property string iconName
    property color iconColor: destructive ? Theme.dangerText : Theme.link
    default property alias fields: fields.data
    // Buttons at the left, away from the action.
    property alias extraActions: extra.data
    signal accepted()

    function accept(): void {
        if (!actionEnabled)
            return
        accepted()
        if (closeOnAccept)
            close()
    }

    parent: T.Overlay.overlay
    anchors.centerIn: parent
    width: Math.min(460, (parent?.width ?? 460) - 2 * Theme.spaceXl)
    implicitHeight: contentItem.implicitHeight + topPadding + bottomPadding
    padding: Theme.spaceXl
    modal: true
    focus: true
    closePolicy: T.Popup.CloseOnEscape

    T.Overlay.modal: Rectangle {
        color: Qt.alpha(Theme.field, Theme.dark ? 0.72 : 0.5)
        Behavior on opacity { NumberAnimation { duration: Theme.motionNormal } }
    }
    enter: Transition {
        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.motionNormal }
        NumberAnimation { property: "scale"; from: 0.96; to: 1; duration: Theme.motionSlow; easing.type: Easing.OutCubic }
    }
    exit: Transition { NumberAnimation { property: "opacity"; from: 1; to: 0; duration: Theme.motionFast } }

    background: Rectangle {
        radius: Theme.radiusHero
        color: Theme.card
        border.color: Theme.border
        Shadow { z: -1; radius: Theme.radiusHero }
    }
    contentItem: ColumnLayout {
        spacing: Theme.spaceM
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spaceM
            AppIcon {
                Layout.alignment: Qt.AlignTop
                visible: sheet.iconName !== ""
                name: sheet.iconName
                size: 28
                color: sheet.iconColor
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.spaceXs
                AppText {
                    Layout.fillWidth: true
                    role: "heading"
                    font.pixelSize: 18
                    wrapMode: Text.Wrap
                    text: sheet.title
                    Accessible.role: Accessible.Heading
                    Accessible.name: text
                }
                AppText {
                    Layout.fillWidth: true
                    visible: text !== ""
                    muted: true
                    wrapMode: Text.Wrap
                    lineHeight: 1.25
                    text: sheet.text
                }
            }
        }
        ColumnLayout {
            id: fields
            Layout.fillWidth: true
            spacing: Theme.spaceM
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: Theme.spaceS
            spacing: Theme.spaceS
            RowLayout { id: extra; spacing: Theme.spaceS }
            Item { Layout.fillWidth: true }
            PushButton {
                text: sheet.cancelText
                onClicked: sheet.close()
            }
            PushButton {
                visible: text !== ""
                variant: sheet.destructive ? "destructive" : "primary"
                text: sheet.actionText
                enabled: sheet.actionEnabled
                onClicked: sheet.accept()
            }
        }
    }
}
