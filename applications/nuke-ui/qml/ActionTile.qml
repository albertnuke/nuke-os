// Nuke.Ui. MIT.
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T

// A card that is a button: a large icon, a title and a line of detail.
// `primary` fills it with the accent (one per view); `checked` outlines the
// current choice of a group; `vertical` puts the icon above centred text.
T.AbstractButton {
    id: control
    property string subtitle
    property string iconName
    property int iconSize: 36
    property bool primary: false
    property bool vertical: false
    readonly property bool lit: hovered || visualFocus

    implicitWidth: 240
    implicitHeight: Math.max(72, contentItem.implicitHeight + topPadding + bottomPadding)
    padding: Theme.spaceL
    hoverEnabled: true
    opacity: enabled ? 1 : 0.45
    scale: down ? 0.985 : 1
    Behavior on scale { NumberAnimation { duration: Theme.motionFast } }
    Accessible.name: subtitle === "" ? text : text + ", " + subtitle

    contentItem: GridLayout {
        columns: control.vertical ? 1 : 2
        columnSpacing: Theme.spaceL
        rowSpacing: Theme.spaceM
        AppIcon {
            Layout.alignment: Qt.AlignCenter
            visible: control.iconName !== ""
            name: control.iconName
            size: control.iconSize
            color: control.primary ? Theme.accentInk : control.checked ? Theme.link : Theme.text
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            AppText {
                Layout.fillWidth: true
                horizontalAlignment: control.vertical ? Text.AlignHCenter : Text.AlignLeft
                text: control.text
                color: control.primary ? Theme.accentInk : Theme.text
                font.weight: Font.DemiBold
                wrapMode: Text.Wrap
            }
            AppText {
                Layout.fillWidth: true
                horizontalAlignment: control.vertical ? Text.AlignHCenter : Text.AlignLeft
                visible: text !== ""
                role: "caption"
                text: control.subtitle
                color: control.primary ? Theme.accentInk : Theme.textMuted
                wrapMode: Text.Wrap
            }
        }
    }
    background: Rectangle {
        radius: Theme.radiusCard
        color: control.primary ? (control.down ? Theme.accentPressed : control.lit ? Theme.accentHover : Theme.accent)
             : control.checked ? Qt.tint(Theme.card, Qt.alpha(Theme.accent, 0.16))
             : control.down ? Theme.border : control.lit ? Theme.cardHover : Theme.card
        border.width: control.checked ? 2 : control.primary ? 0 : 1
        border.color: control.checked ? Theme.accent : control.lit ? Qt.tint(Theme.border, Qt.alpha(Theme.text, 0.18)) : Theme.border
        Behavior on border.color { ColorAnimation { duration: Theme.motionFast } }
        Behavior on color { ColorAnimation { duration: Theme.motionFast } }
        FocusRing { visible: control.visualFocus; targetRadius: Theme.radiusCard }
    }
}
