// Nuke.Ui. MIT.
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T

// A clickable row: icon, title, subtitle and, at the right, `trailing` items.
// `highlighted` marks the current row with the accent.
T.ItemDelegate {
    id: control
    property string subtitle
    property string iconName
    default property alias trailing: extra.data

    implicitWidth: 320
    implicitHeight: Math.max(44, contentItem.implicitHeight + topPadding + bottomPadding)
    horizontalPadding: Theme.spaceM
    verticalPadding: Theme.spaceS
    hoverEnabled: true
    opacity: enabled ? 1 : 0.45
    Accessible.name: subtitle === "" ? text : text + ", " + subtitle

    contentItem: RowLayout {
        spacing: Theme.spaceM
        AppIcon {
            visible: control.iconName !== ""
            name: control.iconName
            size: 20
            color: control.highlighted ? Theme.accentInk : Theme.textMuted
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            AppText {
                Layout.fillWidth: true
                text: control.text
                color: control.highlighted ? Theme.accentInk : Theme.text
                font.weight: Font.Medium
            }
            AppText {
                Layout.fillWidth: true
                visible: text !== ""
                role: "caption"
                text: control.subtitle
                color: control.highlighted ? Theme.accentInk : Theme.textMuted
            }
        }
        RowLayout {
            id: extra
            spacing: Theme.spaceS
        }
    }
    background: Rectangle {
        radius: Theme.radiusControl
        color: control.highlighted ? Theme.accent : control.down ? Theme.border
             : control.hovered || control.visualFocus ? Theme.cardHover : Qt.alpha(Theme.cardHover, 0)
        Behavior on color { ColorAnimation { duration: Theme.motionFast } }
        FocusRing { visible: control.visualFocus; anchors.margins: 0; radius: Theme.radiusControl }
    }
}
