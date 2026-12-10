// Nuke Calendar: files in, files out. MIT.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import Nuke.Ui

Sheet {
    id: sheet
    required property Store store
    property var files: []
    title: qsTr("Import and export")
    text: qsTr("Calendar files (.ics) come from most calendars and many websites. Your events stay on this computer.")
    cancelText: qsTr("Close")
    onAboutToShow: files = store.calendarFiles()

    SectionHeader { Layout.fillWidth: true; text: qsTr("Import") }
    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: sheet.files.length === 0 ? 84 : Math.min(220, sheet.files.length * 54 + 8)
        radius: Theme.radiusControl
        color: Theme.field
        border.color: Theme.border
        ListView {
            id: list
            anchors.fill: parent
            anchors.margins: 4
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: sheet.files
            T.ScrollBar.vertical: ThinScrollBar {}
            delegate: ListRow {
                required property var modelData
                width: list.width
                text: modelData.name
                subtitle: modelData.folder
                onClicked: { sheet.close(); sheet.store.importFile(modelData.path) }
            }
        }
        AppText {
            anchors.centerIn: parent
            width: parent.width - 2 * Theme.spaceL
            visible: sheet.files.length === 0
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            muted: true
            text: qsTr("Put a .ics file in Downloads or Documents, or drop it on the calendar.")
        }
    }
    SectionHeader { Layout.fillWidth: true; text: qsTr("Export") }
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spaceM
        AppText { Layout.fillWidth: true; muted: true; wrapMode: Text.Wrap; text: qsTr("Every event, as one file in Documents.") }
        PushButton { text: qsTr("Export"); enabled: sheet.store.count > 0; onClicked: { sheet.close(); sheet.store.exportAll() } }
    }
}
