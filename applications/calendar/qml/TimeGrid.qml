// Nuke Calendar: one or seven days with their hours. MIT.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import Nuke.Ui

PageView {
    id: root
    required property string date
    required property Store store
    property int count: 7
    signal selected(string date)
    signal create(string date, string time)
    signal edit(string uid)
    readonly property int hour: 52
    readonly property int gutter: 64
    readonly property string first: count === 7 ? Dates.weekStart(date) : date
    readonly property var days: { store.revision; return store.days(first, Dates.addDays(first, count - 1)) }
    readonly property real dayWidth: (width - gutter) / count
    readonly property int allDayRows: {
        let most = 0
        for (const d in days)
            most = Math.max(most, days[d].filter(e => e.allDay).length)
        return Math.min(4, most)
    }

    // Show the working day, or now.
    function settle(): void { flick.contentY = Math.max(0, Math.min(flick.contentHeight - flick.height, (first <= Dates.today && Dates.today <= Dates.addDays(first, count - 1) ? Math.max(60, Dates.minute - 150) : 450) / 60 * hour)) }
    onCurrentChanged: if (current) Qt.callLater(settle)
    onHeightChanged: if (current) Qt.callLater(settle)

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        Row {
            Layout.fillWidth: true
            Layout.leftMargin: root.gutter
            visible: root.count > 1
            Repeater {
                model: root.count
                T.AbstractButton {
                    id: head
                    required property int index
                    readonly property string day: Dates.addDays(root.first, index)
                    readonly property bool today: day === Dates.today
                    width: root.dayWidth
                    implicitHeight: 58
                    hoverEnabled: true
                    Accessible.name: Dates.longDate(day)
                    onClicked: root.selected(day)
                    contentItem: Column {
                        topPadding: 6
                        spacing: 2
                        AppText { anchors.horizontalCenter: parent.horizontalCenter; role: "caption"; font.weight: Font.DemiBold; color: head.today ? Theme.link : Theme.textMuted; text: Dates.format(head.day, "ddd") }
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 30; height: 30; radius: 15
                            color: head.today ? Theme.accent : head.day === root.date || head.hovered ? Theme.cardHover : Qt.alpha(Theme.cardHover, 0)
                            AppText { anchors.centerIn: parent; role: "heading"; color: head.today ? Theme.accentInk : Theme.text; text: Dates.day(head.day) }
                        }
                    }
                    background: Item { FocusRing { visible: head.visualFocus } }
                }
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: root.allDayRows * 22 + 8
            visible: root.allDayRows > 0
            AppText { width: root.gutter - 10; y: 6; horizontalAlignment: Text.AlignRight; role: "caption"; muted: true; text: qsTr("all day") }
            Repeater {
                model: root.count
                Column {
                    id: whole
                    required property int index
                    x: root.gutter + index * root.dayWidth + 3
                    y: 4
                    width: root.dayWidth - 6
                    spacing: 2
                    Repeater {
                        model: (root.days[Dates.addDays(root.first, whole.index)] ?? []).filter(e => e.allDay).slice(0, 4)
                        EventChip { required property var modelData; entry: modelData; width: whole.width; onClicked: root.edit(entry.uid) }
                    }
                }
            }
        }
        Divider { Layout.fillWidth: true }

        Flickable {
            id: flick
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentHeight: 24 * root.hour + 12
            boundsBehavior: Flickable.StopAtBounds
            clip: true
            T.ScrollBar.vertical: ThinScrollBar {}

            Repeater {
                model: 24
                Item {
                    id: line
                    required property int index
                    y: index * root.hour + 6
                    width: flick.width
                    height: root.hour
                    AppText { visible: line.index > 0; y: -height / 2; width: root.gutter - 10; horizontalAlignment: Text.AlignRight; role: "caption"; muted: true; text: Dates.hour(line.index) }
                    Rectangle { x: root.gutter; width: parent.width - x; height: 1; color: Theme.border; opacity: 0.7 }
                }
            }
            Repeater {
                model: root.count
                Item {
                    id: column
                    required property int index
                    readonly property string day: Dates.addDays(root.first, index)
                    readonly property var entries: root.store.columns(root.days[day] ?? [])
                    x: root.gutter + index * root.dayWidth
                    y: 6
                    width: root.dayWidth
                    height: 24 * root.hour
                    Rectangle { anchors.fill: parent; visible: root.count > 1 && column.day === Dates.today; color: Qt.alpha(Theme.accent, Theme.dark ? 0.08 : 0.05) }
                    Rectangle { width: 1; height: parent.height; color: Theme.border; opacity: 0.7 }
                    TapHandler {
                        onTapped: (point, button) => {
                            root.selected(column.day)
                            if (tapCount === 2)
                                root.create(column.day, Dates.addMinutes("00:00", Math.floor(point.position.y / root.hour * 2) * 30))
                        }
                    }
                    Item {
                        visible: column.day === Dates.today
                        y: Dates.minute / 60 * root.hour
                        width: parent.width
                        Rectangle { y: -1; width: parent.width; height: 2; color: Theme.danger }
                        Rectangle { x: -5; y: -5; width: 10; height: 10; radius: 5; color: Theme.danger }
                    }
                    Repeater {
                        model: column.entries
                        T.AbstractButton {
                            id: block
                            required property var modelData
                            readonly property color tone: (Theme.accents.find(a => a.name === modelData.color) ?? Theme.currentAccent).accent
                            readonly property real slot: (column.width - 8) / modelData.columns
                            x: 4 + modelData.column * slot
                            y: modelData.from / 60 * root.hour + 1
                            width: slot - 2
                            height: Math.max(root.hour / 2, (modelData.to - modelData.from) / 60 * root.hour) - 2
                            hoverEnabled: true
                            text: modelData.title
                            Accessible.name: Dates.time(modelData.start) + " " + text
                            onClicked: root.edit(modelData.uid)
                            background: Rectangle {
                                radius: Theme.radiusControl - 2
                                color: Qt.tint(Theme.window, Qt.alpha(block.tone, block.hovered ? 0.42 : Theme.dark ? 0.30 : 0.16))
                                Behavior on color { ColorAnimation { duration: Theme.motionFast } }
                                Rectangle { x: 3; y: 4; width: 3; height: parent.height - 8; radius: 1.5; color: block.tone }
                                FocusRing { visible: block.visualFocus }
                            }
                            contentItem: Column {
                                clip: true
                                leftPadding: 12
                                topPadding: block.height < 34 ? 2 : 5
                                spacing: 1
                                AppText { width: block.width - 16; role: "caption"; font.weight: Font.DemiBold; textFormat: Text.PlainText; wrapMode: block.height > 60 ? Text.Wrap : Text.NoWrap; maximumLineCount: block.height > 60 ? 2 : 1; text: block.text }
                                AppText { width: block.width - 16; visible: block.height >= 40; role: "caption"; muted: true; text: Dates.time(block.modelData.start) + " – " + Dates.time(block.modelData.end) }
                                AppText { width: block.width - 16; visible: block.height >= 74 && text !== ""; role: "caption"; muted: true; textFormat: Text.PlainText; text: block.modelData.location }
                            }
                        }
                    }
                }
            }
        }
    }
}
