// Nuke Settings: a scrolling page with its title. MIT.
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import Nuke.Ui

PageView {
    id: root
    property string title
    property string intro
    default property alias content: body.data
    readonly property int margin: width < 560 ? Theme.spaceL : Theme.spaceXxl

    onCurrentChanged: if (current) flick.contentY = 0

    Flickable {
        id: flick
        anchors.fill: parent
        contentHeight: column.implicitHeight + 2 * root.margin
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        T.ScrollBar.vertical: ThinScrollBar {}
        ColumnLayout {
            id: column
            x: Math.max(root.margin, (flick.width - width) / 2)
            y: root.margin
            width: Math.min(760, flick.width - 2 * root.margin)
            spacing: Theme.spaceXl
            ColumnLayout {
                Layout.fillWidth: true
                visible: root.title !== ""
                spacing: Theme.spaceXs
                AppText { Layout.fillWidth: true; role: "title"; text: root.title; Accessible.role: Accessible.Heading; Accessible.name: text }
                AppText { Layout.fillWidth: true; visible: text !== ""; muted: true; wrapMode: Text.Wrap; lineHeight: 1.25; text: root.intro }
            }
            ColumnLayout {
                id: body
                Layout.fillWidth: true
                spacing: Theme.spaceL
            }
        }
    }
}
