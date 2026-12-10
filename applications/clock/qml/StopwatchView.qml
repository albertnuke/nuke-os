// Nuke Clock: the stopwatch. MIT.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import Nuke.Ui

PageView {
    id: root
    required property Stopwatch watch
    readonly property bool beside: width > 680 && watch.laps.length > 0

    ColumnLayout {
        id: main
        anchors { top: parent.top; bottom: parent.bottom; left: parent.left }
        anchors.margins: Theme.spaceXl
        width: (root.beside ? root.width - 300 - Theme.spaceXl : root.width) - 2 * Theme.spaceXl
        spacing: Theme.spaceXl
        Item { Layout.fillHeight: true }
        Item {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: Math.min(360, main.width, root.height - 140)
            implicitHeight: implicitWidth
            ProgressRing {
                anchors.fill: parent
                thickness: 14
                ticks: true
                track: Theme.dark ? Theme.card : Theme.border
                color: Theme.accent
                dot: Theme.accentInk
                value: root.watch.elapsed % 60000 / 60000
            }
            Column {
                anchors.centerIn: parent
                spacing: Theme.spaceXs
                TimeText { anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: root.watch.elapsed < 3600000 ? 58 : 46; text: root.watch.text(root.watch.elapsed, true) }
                AppText { anchors.horizontalCenter: parent.horizontalCenter; visible: text !== ""; role: "heading"; muted: true; text: root.watch.laps.length > 0 ? qsTr("Lap %1").arg(root.watch.laps.length + 1) : "" }
            }
        }
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: Theme.spaceM
            PushButton { enabled: root.watch.elapsed > 0; iconName: "nuke:reset"; text: qsTr("Reset"); onClicked: root.watch.reset() }
            PushButton { implicitWidth: 150; variant: "primary"; iconName: root.watch.running ? "nuke:pause" : "nuke:play"; text: root.watch.running ? qsTr("Pause") : root.watch.elapsed > 0 ? qsTr("Go on") : qsTr("Start"); onClicked: root.watch.toggle() }
            PushButton { enabled: root.watch.running; iconName: "nuke:flag"; text: qsTr("Lap"); onClicked: root.watch.lap() }
        }
        Item { Layout.fillHeight: true }
    }
    Card {
        anchors { top: parent.top; right: parent.right }
        anchors.margins: Theme.spaceXl
        visible: root.beside
        width: 300
        height: Math.min(root.height - 2 * Theme.spaceXl, list.contentHeight + 2 * padding)
        padding: Theme.spaceS
        ListView {
            id: list
            anchors.fill: parent
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: root.watch.laps
            T.ScrollBar.vertical: ThinScrollBar {}
            delegate: Item {
                id: row
                required property var modelData
                required property int index
                width: list.width
                height: 46
                RowLayout {
                    anchors { fill: parent; leftMargin: Theme.spaceM; rightMargin: Theme.spaceM }
                    AppText { Layout.preferredWidth: 28; muted: true; text: row.modelData.number }
                    AppText {
                        Layout.fillWidth: true
                        font.weight: Font.DemiBold
                        font.features: { "tnum": 1 }
                        color: row.modelData.best ? Theme.success : row.modelData.worst ? Theme.warning : Theme.text
                        text: root.watch.text(row.modelData.time, true) + (row.modelData.best ? "  " + qsTr("fastest") : row.modelData.worst ? "  " + qsTr("slowest") : "")
                    }
                    AppText { muted: true; font.features: { "tnum": 1 } text: root.watch.text(row.modelData.total, true) }
                }
                Divider { visible: row.index < list.count - 1; anchors.bottom: parent.bottom; width: parent.width }
            }
        }
    }
}
