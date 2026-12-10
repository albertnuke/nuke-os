// Nuke System Monitor: a titled graph of the last minute. MIT.
import QtQuick
import QtQuick.Layouts
import Nuke.Ui

Card {
    id: root
    property string title
    property string value
    property string scaleText
    property alias graph: graph
    property int graphHeight: 170
    default property alias details: details.data
    padding: Theme.spaceL + 4

    ColumnLayout {
        anchors.fill: parent
        spacing: Theme.spaceM
        RowLayout {
            Layout.fillWidth: true
            AppText { role: "heading"; text: root.title }
            Item { Layout.fillWidth: true }
            AppText { role: "title"; font.features: { "tnum": 1 } text: root.value }
        }
        Graph {
            id: graph
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredHeight: root.graphHeight
            color: Theme.dataCold
            gridColor: Qt.alpha(Theme.border, 0.55)
            Accessible.role: Accessible.Chart
            Accessible.name: root.title + " " + root.value
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: -Theme.spaceS
            AppText { role: "caption"; muted: true; text: qsTr("60 seconds ago") }
            Item { Layout.fillWidth: true }
            AppText { role: "caption"; muted: true; text: root.scaleText }
            Item { Layout.fillWidth: true }
            AppText { role: "caption"; muted: true; text: qsTr("now") }
        }
        Flow {
            id: details
            Layout.fillWidth: true
            visible: children.length > 0
            spacing: Theme.spaceXl
        }
    }
}
