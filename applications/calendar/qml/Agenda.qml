// Nuke Calendar: the selected day, beside the month. MIT.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import Nuke.Ui

Rectangle {
    id: root
    required property string date
    required property Store store
    signal create(string date)
    signal edit(string uid)
    readonly property var entries: { store.revision; return store.days(date, date)[date] ?? [] }
    color: Qt.tint(Theme.window, Qt.alpha(Theme.field, Theme.dark ? 0.55 : 0.6))
    Rectangle { width: 1; height: parent.height; color: Theme.border }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theme.spaceL + 4
        spacing: Theme.spaceM
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spaceM
            AppText { role: "display"; font.pixelSize: 52; text: Dates.day(root.date) }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                AppText { Layout.fillWidth: true; role: "heading"; color: root.date === Dates.today ? Theme.link : Theme.text; text: root.date === Dates.today ? qsTr("Today") : Dates.format(root.date, "dddd") }
                AppText { Layout.fillWidth: true; role: "caption"; muted: true; text: (root.date === Dates.today ? Dates.format(root.date, "dddd") : Dates.format(root.date, "MMMM yyyy")) + "  ·  " + qsTr("week %1").arg(Dates.week(root.date)) }
            }
        }
        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: count > 0
            clip: true
            spacing: Theme.spaceS
            boundsBehavior: Flickable.StopAtBounds
            model: root.entries
            T.ScrollBar.vertical: ThinScrollBar {}
            delegate: T.AbstractButton {
                id: row
                required property var modelData
                readonly property color tone: (Theme.accents.find(a => a.name === modelData.color) ?? Theme.currentAccent).accent
                width: list.width
                implicitHeight: contentItem.implicitHeight + 20
                hoverEnabled: true
                text: modelData.title
                Accessible.name: text
                onClicked: root.edit(modelData.uid)
                background: Rectangle {
                    radius: Theme.radiusControl
                    color: row.hovered ? Theme.cardHover : Theme.card
                    border.color: Theme.border
                    Rectangle { x: 6; y: 8; width: 4; height: parent.height - 16; radius: 2; color: row.tone }
                    FocusRing { visible: row.visualFocus }
                }
                contentItem: Item {
                    implicitHeight: lines.implicitHeight
                    Column {
                        id: lines
                        x: 20
                        y: 10
                        width: parent.width - 30
                        spacing: 2
                        AppText { width: parent.width; font.weight: Font.DemiBold; textFormat: Text.PlainText; wrapMode: Text.Wrap; maximumLineCount: 2; text: row.text }
                        AppText { width: parent.width; role: "caption"; muted: true; text: (row.modelData.allDay ? qsTr("All day") : Dates.time(row.modelData.start) + " – " + Dates.time(row.modelData.end)) + (row.modelData.repeats ? "  ·  " + qsTr("repeats") : "") }
                        AppText { width: parent.width; visible: text !== ""; role: "caption"; muted: true; textFormat: Text.PlainText; text: row.modelData.location }
                    }
                }
            }
        }
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: list.count === 0
            Column {
                anchors.centerIn: parent
                width: parent.width
                spacing: Theme.spaceM
                Image { anchors.horizontalCenter: parent.horizontalCenter; source: "qrc:/qt/qml/Nuke/Ui/art/mark.svg"; sourceSize: Qt.size(72, 72); opacity: 0.85; Accessible.ignored: true }
                AppText { width: parent.width; horizontalAlignment: Text.AlignHCenter; role: "heading"; text: qsTr("A free day") }
                AppText { width: parent.width; horizontalAlignment: Text.AlignHCenter; role: "caption"; muted: true; wrapMode: Text.Wrap; text: qsTr("Double-click a day to add something to it.") }
            }
        }
        PushButton { Layout.fillWidth: true; iconName: "list-add-symbolic"; text: qsTr("New event"); onClicked: root.create(root.date) }
    }
}
