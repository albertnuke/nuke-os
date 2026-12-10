// Nuke System Monitor: a page whose content scrolls and stays readable when wide. MIT.
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import Nuke.Ui

PageView {
    id: root
    default property alias content: column.data
    property int maximumWidth: 1100
    readonly property int margin: width < 600 ? Theme.spaceL : Theme.spaceXl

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
            x: (flick.width - width) / 2
            y: root.margin
            width: Math.min(root.maximumWidth, flick.width - 2 * root.margin)
            spacing: Theme.spaceL
        }
    }
}
