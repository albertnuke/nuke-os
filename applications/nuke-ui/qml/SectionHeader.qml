// Nuke.Ui. MIT.
import QtQuick
import QtQuick.Layouts

// A heading above a card or list, with an optional detail at the right.
RowLayout {
    id: root
    property string text
    property string detail

    spacing: Theme.spaceS
    AppText {
        Layout.fillWidth: true
        role: "heading"
        text: root.text
        Accessible.role: Accessible.Heading
        Accessible.name: text
    }
    AppText {
        visible: text !== ""
        role: "caption"
        muted: true
        text: root.detail
    }
}
