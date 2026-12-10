// Nuke System Monitor: how full the disks are and how busy. MIT.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Nuke.Ui

ScrollPage {
    id: root
    required property Monitor monitor

    GraphCard {
        Layout.fillWidth: true
        graphHeight: 200
        title: qsTr("Disk activity")
        graph.values: root.monitor.diskRead
        graph.second: root.monitor.diskWritten
        graph.secondColor: Theme.dataWarm
        graph.minimumTop: 102400
        scaleText: qsTr("top: %1").arg(Format.rate(graph.scaleTop))
        Legend { color: Theme.dataCold; label: qsTr("Reading"); value: Format.rate(root.monitor.diskRead[60]) }
        Legend { color: Theme.dataWarm; label: qsTr("Writing"); value: Format.rate(root.monitor.diskWritten[60]) }
    }
    SectionHeader { Layout.fillWidth: true; Layout.topMargin: Theme.spaceS; text: qsTr("Storage") }
    Repeater {
        model: root.monitor.volumes
        Card {
            id: card
            required property var modelData
            readonly property real share: modelData.used / modelData.total
            Layout.fillWidth: true
            RowLayout {
                anchors.fill: parent
                spacing: Theme.spaceL
                AppIcon { name: "drive-harddisk"; size: 40 }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spaceS
                    RowLayout {
                        Layout.fillWidth: true
                        AppText { role: "heading"; text: card.modelData.name }
                        AppText { Layout.fillWidth: true; role: "caption"; muted: true; elide: Text.ElideMiddle; text: card.modelData.path + "  ·  " + card.modelData.device + "  ·  " + card.modelData.type }
                        AppText { font.weight: Font.DemiBold; text: qsTr("%1%").arg(Math.round(card.share * 100)) }
                    }
                    Meter { Layout.fillWidth: true; value: card.share }
                    AppText { role: "caption"; muted: true; text: qsTr("%1 used, %2 free of %3").arg(Format.size(card.modelData.used)).arg(Format.size(card.modelData.free)).arg(Format.size(card.modelData.total)) }
                }
            }
        }
    }
}
