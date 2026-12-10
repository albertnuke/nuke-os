// Nuke Calendar: a small month to pick a day from. MIT.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import Nuke.Ui

ColumnLayout {
    id: root
    property string date
    property string shown: date
    signal picked(string date)
    spacing: Theme.spaceXs
    RowLayout {
        Layout.fillWidth: true
        IconButton { iconName: "go-previous-symbolic"; text: qsTr("Previous month"); onClicked: root.shown = Dates.addMonths(root.shown, -1) }
        AppText { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; font.weight: Font.DemiBold; text: Dates.format(root.shown, "MMMM yyyy") }
        IconButton { iconName: "go-next-symbolic"; text: qsTr("Next month"); onClicked: root.shown = Dates.addMonths(root.shown, 1) }
    }
    Grid {
        columns: 7
        Repeater {
            model: Dates.weekdays
            AppText { required property string modelData; width: 36; height: 24; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; role: "caption"; muted: true; text: modelData.slice(0, 2) }
        }
        Repeater {
            model: Dates.monthGrid(root.shown)
            T.AbstractButton {
                id: day
                required property string modelData
                readonly property bool here: modelData === root.date
                implicitWidth: 36
                implicitHeight: 32
                hoverEnabled: true
                Accessible.name: Dates.longDate(modelData)
                onClicked: root.picked(modelData)
                contentItem: AppText {
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    color: day.here ? Theme.accentInk : day.modelData === Dates.today ? Theme.link : Dates.sameMonth(day.modelData, root.shown) ? Theme.text : Theme.textMuted
                    font.weight: day.here || day.modelData === Dates.today ? Font.Bold : Font.Normal
                    text: Dates.day(day.modelData)
                }
                background: Rectangle {
                    anchors.centerIn: parent
                    width: 30; height: 30; radius: 15
                    color: day.here ? Theme.accent : day.hovered ? Theme.cardHover : Qt.alpha(Theme.cardHover, 0)
                    FocusRing { visible: day.visualFocus; targetRadius: 15 }
                }
            }
        }
    }
}
