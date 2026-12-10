// Nuke Settings: battery and power. MIT.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Nuke.Ui

SettingsPage {
    id: root
    required property SystemInfo system
    intro: system.batteries.length === 0 ? qsTr("This computer runs on mains power.") : ""
    Repeater {
        model: root.system.batteries
        Card {
            id: battery
            required property var modelData
            Layout.fillWidth: true
            RowLayout {
                anchors.fill: parent
                spacing: Theme.spaceL
                AppIcon { name: "preferences-system-power-management"; size: 44 }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spaceS
                    RowLayout {
                        Layout.fillWidth: true
                        AppText { Layout.fillWidth: true; role: "heading"; text: qsTr("Battery") }
                        AppText { font.weight: Font.DemiBold; text: qsTr("%1%").arg(battery.modelData.percent) }
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 8
                        radius: 4
                        color: Theme.border
                        Rectangle { width: parent.width * battery.modelData.percent / 100; height: 8; radius: 4; color: battery.modelData.percent <= 15 ? Theme.dataHot : Theme.dataMild }
                    }
                    AppText { role: "caption"; muted: true; text: ({ Charging: qsTr("Charging"), Discharging: qsTr("In use"), Full: qsTr("Full"), "Not charging": qsTr("Plugged in, not charging") })[battery.modelData.status] ?? battery.modelData.status }
                }
            }
        }
    }
    Tools {
        tools: [
            { program: "lxqt-config-powermanagement", icon: "preferences-system-power-management", title: qsTr("Power management"), text: qsTr("When to sleep, what the lid and power button do") },
            { program: "lxqt-leave", icon: "system-shutdown", title: qsTr("Leave"), text: qsTr("Lock, log out, sleep, restart or shut down") }
        ]
    }
}
