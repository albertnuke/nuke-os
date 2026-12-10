// Nuke.Ui. MIT.
import QtQuick

// Text in the kit's type scale: role "display", "title", "heading", "body" or
// "caption"; muted for secondary text.
Text {
    property string role: "body"
    property bool muted: false

    // Single font properties, so that an app can set font.weight alone.
    readonly property font typeface: role === "display" ? Theme.fontDisplay
                                : role === "title" ? Theme.fontTitle
                                : role === "heading" ? Theme.fontHeading
                                : role === "caption" ? Theme.fontCaption : Theme.fontBody

    font.family: typeface.family
    font.pixelSize: typeface.pixelSize
    font.weight: typeface.weight
    color: muted ? Theme.textMuted : Theme.text
    linkColor: Theme.link
    textFormat: Text.PlainText
    elide: wrapMode === Text.NoWrap ? Text.ElideRight : Text.ElideNone
}
