// Nuke Clock: choosing a place. MIT.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import Nuke.Ui

Sheet {
    id: sheet
    required property WorldClock clock
    function choose(zone: string): void { clock.add(zone); close() }
    title: qsTr("Add a city")
    onAboutToShow: field.text = ""
    onOpened: field.forceActiveFocus()
    SearchField { id: field; Layout.fillWidth: true; placeholderText: qsTr("City or region"); Keys.onReturnPressed: if (list.count > 0) sheet.choose(list.model[0].zone) }
    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 260
        radius: Theme.radiusControl
        color: Theme.field
        border.color: Theme.border
        ListView {
            id: list
            anchors.fill: parent
            anchors.margins: 4
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: sheet.clock.search(field.text)
            T.ScrollBar.vertical: ThinScrollBar {}
            delegate: ListRow {
                id: row
                required property var modelData
                width: list.width
                text: modelData.city
                subtitle: modelData.region
                onClicked: sheet.choose(modelData.zone)
                AppText { readonly property var there: sheet.clock.at(row.modelData.zone); muted: true; text: there.time + (there.suffix ? " " + there.suffix : "") }
            }
        }
        AppText { anchors.centerIn: parent; width: parent.width - 2 * Theme.spaceL; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; visible: list.count === 0; muted: true; text: qsTr("No such place. Try the nearest large city.") }
    }
}
