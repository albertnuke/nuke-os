// Nuke Settings: input devices, and the keys worth knowing. MIT.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Nuke.Ui

SettingsPage {
    id: root
    Tools {
        tools: [
            { program: "lxqt-config-input", icon: "preferences-desktop-keyboard", title: qsTr("Keyboard and mouse"), text: qsTr("Layout, repeat, pointer and cursor") }
        ]
    }
    SectionHeader { Layout.fillWidth: true; text: qsTr("Shortcuts") }
    Card {
        Layout.fillWidth: true
        verticalPadding: Theme.spaceXs
        ColumnLayout {
            anchors.fill: parent
            spacing: 0
            Repeater {
                // branding/labwc/rc.xml; tests/build/apps-test.sh compares.
                model: [
                    { keys: "Super", action: qsTr("Open the menu") },
                    { keys: "Super+E", action: qsTr("Files") },
                    { keys: "Super+T", action: qsTr("Terminal") },
                    { keys: "Super+I", action: qsTr("Settings") },
                    { keys: "Super+P", action: qsTr("Displays") },
                    { keys: "Super+Space", action: qsTr("Run a command") },
                    { keys: "Print", action: qsTr("Screenshot") },
                    { keys: "Shift+Print", action: qsTr("Screenshot of a part of the screen") },
                    { keys: "Alt+Print", action: qsTr("Screenshot of a window") },
                    { keys: "Super+L", action: qsTr("Lock the screen") },
                    { keys: "Super+D", action: qsTr("Show the desktop") },
                    { keys: "Super+Left", action: qsTr("Window to the left half; Right for the right half") },
                    { keys: "Super+Up", action: qsTr("Window to full size; Down to restore it") },
                    { keys: "Alt+Tab", action: qsTr("Switch windows") },
                    { keys: "Alt+F4", action: qsTr("Close the window") }
                ]
                ColumnLayout {
                    id: row
                    required property var modelData
                    required property int index
                    Layout.fillWidth: true
                    spacing: 0
                    Divider { Layout.fillWidth: true; visible: row.index > 0 }
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: Theme.spaceS
                        Layout.bottomMargin: Theme.spaceS
                        spacing: Theme.spaceL
                        AppText { Layout.fillWidth: true; wrapMode: Text.Wrap; text: row.modelData.action }
                        KeyCaps { Layout.preferredWidth: implicitWidth; text: row.modelData.keys }
                    }
                }
            }
        }
    }
}
