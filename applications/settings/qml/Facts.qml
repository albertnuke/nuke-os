// Nuke Settings: a card of names and values. rows: {label, value}. MIT.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Nuke.Ui

Card {
    id: root
    property var rows: []
    Layout.fillWidth: true
    verticalPadding: Theme.spaceXs
    ColumnLayout {
        anchors.fill: parent
        spacing: 0
        Repeater {
            model: root.rows
            ColumnLayout {
                id: row
                required property var modelData
                required property int index
                Layout.fillWidth: true
                spacing: 0
                Divider { Layout.fillWidth: true; visible: row.index > 0 }
                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: Theme.spaceM
                    Layout.bottomMargin: Theme.spaceM
                    spacing: Theme.spaceL
                    AppText { Layout.preferredWidth: Math.min(160, root.width * 0.32); muted: true; text: row.modelData.label }
                    AppText { Layout.fillWidth: true; wrapMode: Text.Wrap; textFormat: Text.PlainText; text: row.modelData.value }
                }
            }
        }
    }
}
