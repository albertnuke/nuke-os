// Nuke System Monitor: everything at a glance. MIT.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Nuke.Ui

ScrollPage {
    id: root
    required property Monitor monitor
    signal openPage(int page)
    readonly property bool wide: width >= 760
    readonly property real memoryShare: monitor.memoryTotal > 0 ? monitor.memoryUsed / monitor.memoryTotal : 0

    function percent(share: real): string { return qsTr("%1%").arg(Math.round(share * 100)) }

    GridLayout {
        Layout.fillWidth: true
        columns: root.wide ? 3 : 1
        columnSpacing: Theme.spaceL
        rowSpacing: Theme.spaceL

        GraphCard {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.columnSpan: root.wide ? 2 : 1
            Layout.preferredWidth: 2
            title: qsTr("Processor")
            value: root.percent(root.monitor.cpu)
            graph.values: root.monitor.cpuHistory
            graph.maximum: 1
            AppText { muted: true; text: root.monitor.processor }
            Legend { visible: root.wide; color: Theme.dataCold; label: qsTr("Load"); value: root.monitor.loadAverage }
        }

        Card {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 1
            padding: Theme.spaceL + 4
            ColumnLayout {
                anchors.fill: parent
                spacing: Theme.spaceM
                AppText { role: "heading"; text: qsTr("Memory") }
                Ring {
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: 156
                    implicitHeight: 156
                    thickness: 14
                    value: root.memoryShare
                    color: root.memoryShare < 0.85 ? Theme.accent : root.memoryShare < 0.95 ? Theme.dataWarm : Theme.dataHot
                    trackColor: Theme.border
                    Behavior on value { NumberAnimation { duration: Theme.motionSlow; easing.type: Easing.OutCubic } }
                    Column {
                        anchors.centerIn: parent
                        AppText { anchors.horizontalCenter: parent.horizontalCenter; role: "title"; font.pixelSize: 30; text: root.percent(root.memoryShare) }
                        AppText { anchors.horizontalCenter: parent.horizontalCenter; role: "caption"; muted: true; text: qsTr("in use") }
                    }
                }
                Item { Layout.fillHeight: true }
                Repeater {
                    model: [
                        { label: qsTr("Used"), value: Format.size(root.monitor.memoryUsed) },
                        { label: qsTr("Total"), value: Format.size(root.monitor.memoryTotal) },
                        { label: qsTr("File cache"), value: Format.size(root.monitor.memoryCached) },
                        { label: qsTr("Swap"), value: root.monitor.swapTotal > 0 ? qsTr("%1 of %2").arg(Format.size(root.monitor.swapUsed)).arg(Format.size(root.monitor.swapTotal)) : qsTr("none") }
                    ]
                    RowLayout {
                        id: fact
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.topMargin: -Theme.spaceXs
                        AppText { Layout.fillWidth: true; muted: true; text: fact.modelData.label }
                        AppText { font.weight: Font.DemiBold; text: fact.modelData.value }
                    }
                }
            }
        }
    }

    Card {
        Layout.fillWidth: true
        padding: Theme.spaceL + 4
        ColumnLayout {
            anchors.fill: parent
            spacing: Theme.spaceM
            SectionHeader { Layout.fillWidth: true; text: qsTr("Cores"); detail: root.monitor.cores.length }
            GridLayout {
                Layout.fillWidth: true
                columns: Math.max(1, Math.min(root.monitor.cores.length, Math.floor(root.width / 210)))
                columnSpacing: Theme.spaceXl
                rowSpacing: Theme.spaceM
                uniformCellWidths: true
                Repeater {
                    model: root.monitor.cores.length
                    RowLayout {
                        id: core
                        required property int index
                        readonly property real share: root.monitor.cores[index] ?? 0
                        Layout.fillWidth: true
                        spacing: Theme.spaceS
                        AppText { Layout.preferredWidth: 18; role: "caption"; muted: true; text: core.index + 1 }
                        Meter { Layout.fillWidth: true; fill: Theme.dataCold; warn: false; value: core.share }
                        AppText { Layout.preferredWidth: 36; horizontalAlignment: Text.AlignRight; role: "caption"; text: root.percent(core.share) }
                    }
                }
            }
        }
    }

    GridLayout {
        Layout.fillWidth: true
        columns: root.wide ? 2 : 1
        columnSpacing: Theme.spaceL
        rowSpacing: Theme.spaceL
        uniformCellWidths: true
        ActionTile {
            Layout.fillWidth: true
            iconName: "preferences-system-network"
            text: qsTr("Network")
            subtitle: qsTr("%1 down, %2 up").arg(Format.rate(root.monitor.received[60])).arg(Format.rate(root.monitor.sent[60]))
            onClicked: root.openPage(2)
        }
        ActionTile {
            readonly property var system: root.monitor.volumes[0]
            Layout.fillWidth: true
            iconName: "drive-harddisk"
            text: qsTr("Disks")
            subtitle: system ? qsTr("%1 free of %2").arg(Format.size(system.free)).arg(Format.size(system.total)) : ""
            onClicked: root.openPage(3)
        }
    }
}
