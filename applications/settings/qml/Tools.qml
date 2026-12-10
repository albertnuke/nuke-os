// Nuke Settings: tiles that open other programs. Those that are not installed
// are left out. tools: {program, args, needs, icon, title, text}. MIT.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Nuke.Ui

GridLayout {
    id: root
    property var tools: []
    readonly property var present: tools.filter(t => Programs.has(t.program) && (!t.needs || Programs.has(t.needs)))
    Layout.fillWidth: true
    visible: present.length > 0
    columns: width < 520 || present.length === 1 ? 1 : 2
    columnSpacing: Theme.spaceM
    rowSpacing: Theme.spaceM
    uniformCellWidths: true
    uniformCellHeights: true
    Repeater {
        model: root.present
        ActionTile {
            required property var modelData
            Layout.fillWidth: true
            Layout.fillHeight: true
            iconName: modelData.icon
            text: modelData.title
            subtitle: modelData.text
            onClicked: Programs.start(modelData.program, modelData.args ?? [])
        }
    }
}
