// Nuke System Monitor: what comes in and goes out. MIT.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Nuke.Ui

ScrollPage {
    id: root
    required property Monitor monitor

    GraphCard {
        Layout.fillWidth: true
        graphHeight: 260
        title: qsTr("Network")
        graph.values: root.monitor.received
        graph.second: root.monitor.sent
        graph.secondColor: Theme.dataWarm
        graph.minimumTop: 10240
        scaleText: qsTr("top: %1").arg(Format.rate(graph.scaleTop))
        Legend { color: Theme.dataCold; label: qsTr("Receiving"); value: Format.rate(root.monitor.received[60]) }
        Legend { color: Theme.dataWarm; label: qsTr("Sending"); value: Format.rate(root.monitor.sent[60]) }
    }
    SectionHeader { Layout.fillWidth: true; Layout.topMargin: Theme.spaceS; text: qsTr("Connections") }
    EmptyState {
        Layout.fillWidth: true
        visible: root.monitor.interfaces.length === 0
        iconName: "nuke:offline"
        title: qsTr("Not connected")
        text: qsTr("No network is up.")
    }
    Repeater {
        model: root.monitor.interfaces.length
        Card {
            id: card
            required property int index
            readonly property var link: root.monitor.interfaces[index] ?? ({})
            Layout.fillWidth: true
            RowLayout {
                anchors.fill: parent
                spacing: Theme.spaceL
                AppIcon { name: card.link.wireless ? "network-wireless" : "preferences-system-network"; size: 40 }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    AppText { Layout.fillWidth: true; role: "heading"; text: card.link.name ?? "" }
                    AppText { Layout.fillWidth: true; role: "caption"; muted: true; text: card.link.address || qsTr("No address") }
                }
                ColumnLayout {
                    spacing: 2
                    Legend { Layout.alignment: Qt.AlignRight; color: Theme.dataCold; value: Format.rate(card.link.in ?? 0) }
                    Legend { Layout.alignment: Qt.AlignRight; color: Theme.dataWarm; value: Format.rate(card.link.out ?? 0) }
                }
            }
        }
    }
}
