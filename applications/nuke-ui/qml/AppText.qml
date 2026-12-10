// Nuke.Ui. MIT.
import QtQuick

// Text in the kit's type scale: role "display", "title", "heading", "body" or
// "caption"; muted for secondary text.
Text {
    property string role: "body"
    property bool muted: false

    font: role === "display" ? Theme.fontDisplay
        : role === "title" ? Theme.fontTitle
        : role === "heading" ? Theme.fontHeading
        : role === "caption" ? Theme.fontCaption : Theme.fontBody
    color: muted ? Theme.textMuted : Theme.text
    linkColor: Theme.link
    textFormat: Text.PlainText
    elide: wrapMode === Text.NoWrap ? Text.ElideRight : Text.ElideNone
}
