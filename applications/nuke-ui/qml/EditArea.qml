// Nuke.Ui. MIT.
import QtQuick
import QtQuick.Templates as T

// Text of many lines that scrolls: an editor, or with `readOnly` a page to
// read (textFormat: TextEdit.MarkdownText; links open in the browser).
Rectangle {
    id: root
    property alias text: area.text
    property alias readOnly: area.readOnly
    property alias textFormat: area.textFormat
    property alias placeholderText: area.placeholderText
    property alias area: area
    property alias flickable: flick
    property bool framed: true

    implicitWidth: 320
    implicitHeight: 200
    radius: framed ? Theme.radiusCard : 0
    color: framed ? Theme.field : Qt.alpha(Theme.field, 0)
    border.width: !framed ? 0 : area.activeFocus && !area.readOnly ? 2 : 1
    border.color: area.activeFocus && !area.readOnly ? Theme.accent : Theme.border

    Flickable {
        id: flick
        anchors.fill: parent
        anchors.margins: root.framed ? 2 : 0
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        T.ScrollBar.vertical: ThinScrollBar {}
        T.TextArea.flickable: T.TextArea {
            id: area
            padding: root.framed ? Theme.spaceL - 2 : 0
            rightPadding: Theme.spaceL
            wrapMode: TextEdit.Wrap
            font: Theme.fontBody
            color: Theme.text
            placeholderTextColor: Theme.textMuted
            selectionColor: Theme.accent
            selectedTextColor: Theme.accentInk
            selectByMouse: true
            palette.link: Theme.link
            onLinkActivated: link => Qt.openUrlExternally(link)
            Accessible.name: placeholderText

            AppText {
                x: area.leftPadding
                y: area.topPadding
                width: area.width - area.leftPadding - area.rightPadding
                visible: area.length === 0 && area.preeditText === ""
                text: area.placeholderText
                color: area.placeholderTextColor
                font: area.font
            }
            HoverHandler {
                enabled: area.hoveredLink !== ""
                cursorShape: Qt.PointingHandCursor
            }
        }
    }
}
