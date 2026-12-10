// Nuke Calendar: a month as six weeks. MIT.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Nuke.Ui

PageView {
    id: root
    required property string date   // the selected day
    required property Store store
    signal selected(string date)
    signal create(string date)
    signal edit(string uid)
    readonly property var grid: Dates.monthGrid(date)
    readonly property var days: { store.revision; return store.days(grid[0], grid[41]) }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0
        Row {
            Layout.fillWidth: true
            Repeater {
                model: Dates.weekdays
                AppText {
                    required property string modelData
                    width: root.width / 7
                    height: 32
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    role: "caption"
                    font.weight: Font.DemiBold
                    muted: true
                    text: modelData
                }
            }
        }
        Grid {
            id: cells
            Layout.fillWidth: true
            Layout.fillHeight: true
            columns: 7
            Repeater {
                model: 42
                Rectangle {
                    id: cell
                    required property int index
                    readonly property string day: root.grid[index]
                    readonly property bool here: day === root.date
                    readonly property bool today: day === Dates.today
                    readonly property bool inside: Dates.sameMonth(day, root.date)
                    readonly property var entries: root.days[day] ?? []
                    readonly property int room: Math.max(0, Math.floor((height - 40) / 22))
                    readonly property int shown: entries.length <= room ? entries.length : Math.max(0, room - 1)
                    width: cells.width / 7
                    height: cells.height / 6
                    color: here ? Qt.tint(Theme.window, Qt.alpha(Theme.accent, Theme.dark ? 0.16 : 0.08))
                         : hover.hovered ? Qt.tint(Theme.window, Qt.alpha(Theme.cardHover, 0.6))
                         : inside && !Dates.weekend(day) ? Theme.card : Qt.tint(Theme.window, Qt.alpha(Theme.card, inside ? 0.55 : 0.0))
                    Behavior on color { ColorAnimation { duration: Theme.motionFast } }
                    Accessible.role: Accessible.Cell
                    Accessible.name: Dates.longDate(day) + ", " + qsTr("%n events", "", entries.length)

                    Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Theme.border; opacity: 0.7 }
                    Rectangle { width: parent.width; height: 1; color: Theme.border; opacity: 0.7 }
                    Rectangle { anchors.fill: parent; visible: cell.here; color: "transparent"; border.width: 2; border.color: Theme.accent; z: 2 }

                    HoverHandler { id: hover }
                    TapHandler {
                        onTapped: (point, button) => { root.selected(cell.day); if (tapCount === 2) root.create(cell.day) }
                    }
                    Rectangle {
                        id: number
                        x: 6
                        y: 6
                        width: Math.max(26, label.implicitWidth + 10)
                        height: 26
                        radius: 13
                        color: cell.today ? Theme.accent : Qt.alpha(Theme.accent, 0)
                        AppText {
                            id: label
                            anchors.centerIn: parent
                            font.weight: cell.today || cell.here ? Font.Bold : Font.Medium
                            color: cell.today ? Theme.accentInk : cell.inside ? Theme.text : Theme.textMuted
                            opacity: cell.inside || cell.today ? 1 : 0.7
                            text: Dates.day(cell.day) === 1 && cell.width > 90 ? Dates.format(cell.day, "d MMM") : Dates.day(cell.day)
                        }
                    }
                    Column {
                        x: 5
                        y: 36
                        width: parent.width - 10
                        spacing: 2
                        opacity: cell.inside ? 1 : 0.6
                        Repeater {
                            model: cell.entries.slice(0, cell.shown)
                            EventChip {
                                required property var modelData
                                entry: modelData
                                width: parent?.width ?? 0
                                onClicked: { root.selected(cell.day); root.edit(entry.uid) }
                            }
                        }
                        AppText { visible: cell.entries.length > cell.shown; leftPadding: 5; role: "caption"; muted: true; text: cell.shown === 0 ? qsTr("%n events", "", cell.entries.length) : qsTr("%1 more").arg(cell.entries.length - cell.shown) }
                    }
                }
            }
        }
    }
}
