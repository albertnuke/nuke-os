// Nuke.Ui. MIT.
import QtQuick

// Where the data comes from, as a link, and a note beside it.
Flow {
    id: root
    property string text
    property url link
    property string note

    spacing: Theme.spaceS
    AppText {
        id: label
        role: "caption"
        text: root.text
        color: Theme.link
        font.underline: hover.hovered || activeFocus
        activeFocusOnTab: true
        Accessible.role: Accessible.Link
        Accessible.name: text
        Accessible.onPressAction: Links.open(root.link.toString())
        Keys.onReturnPressed: Links.open(root.link.toString())
        HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: Links.open(root.link.toString()) }
        Tip { text: root.link.toString(); visible: hover.hovered }
    }
    AppText {
        visible: text !== ""
        role: "caption"
        muted: true
        text: root.note
    }
}
