// Nuke Settings: clock, time zone, language. MIT.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import Nuke.Ui

SettingsPage {
    id: root
    signal problem(string text)

    Clock {
        id: clock
        onFailed: reason => root.problem(reason || qsTr("The time settings were not changed."))
    }

    Card {
        Layout.fillWidth: true
        padding: Theme.spaceXl
        ColumnLayout {
            anchors.fill: parent
            spacing: 0
            AppText { role: "display"; font.pixelSize: 56; text: clock.time }
            AppText { Layout.fillWidth: true; muted: true; wrapMode: Text.Wrap; text: clock.date }
        }
    }
    Card {
        Layout.fillWidth: true
        ColumnLayout {
            anchors.fill: parent
            spacing: Theme.spaceM
            RowLayout {
                Layout.fillWidth: true
                visible: clock.adjustable
                spacing: Theme.spaceL
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    AppText { Layout.fillWidth: true; font.weight: Font.DemiBold; text: qsTr("Set the time automatically") }
                    AppText { Layout.fillWidth: true; role: "caption"; muted: true; wrapMode: Text.Wrap; text: !clock.automatic ? qsTr("The computer's own clock is used.") : clock.synchronized ? qsTr("In step with a time server on the internet.") : qsTr("From a time server, as soon as one answers.") }
                }
                Toggle {
                    id: automatic
                    Accessible.name: qsTr("Set the time automatically")
                    enabled: !clock.busy
                    onToggled: clock.setAutomatic(checked)
                    Binding { automatic.checked: clock.automatic; when: !clock.busy }
                }
            }
            Divider { Layout.fillWidth: true; visible: clock.adjustable }
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spaceL
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    AppText { Layout.fillWidth: true; font.weight: Font.DemiBold; text: qsTr("Time zone") }
                    AppText { Layout.fillWidth: true; role: "caption"; muted: true; text: clock.zone.replace(/_/g, " ") }
                }
                PushButton { visible: clock.adjustable; enabled: !clock.busy; text: qsTr("Change"); onClicked: { search.clear(); picker.zone = clock.zone; picker.open(); search.forceActiveFocus() } }
            }
        }
    }
    Tools {
        tools: [
            { program: "lxqt-config-locale", icon: "preferences-desktop-locale", title: qsTr("Language and formats"), text: qsTr("Language, numbers, dates and currency") }
        ]
    }

    Sheet {
        id: picker
        property string zone
        title: qsTr("Time zone")
        text: qsTr("Search for a large city near you.")
        actionText: qsTr("Set time zone")
        actionEnabled: zone !== "" && zone !== clock.zone
        onAccepted: clock.setZone(zone)
        SearchField { id: search; Layout.fillWidth: true; placeholderText: qsTr("City or region") }
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 264
            radius: Theme.radiusControl
            color: Theme.field
            border.color: Theme.border
            ListView {
                id: zones
                anchors.fill: parent
                anchors.margins: 4
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: picker.visible ? clock.zones(search.text) : []
                T.ScrollBar.vertical: ThinScrollBar {}
                delegate: ListRow {
                    required property string modelData
                    width: zones.width
                    text: modelData.split("/").pop().replace(/_/g, " ")
                    subtitle: modelData.split("/").slice(0, -1).join(", ").replace(/_/g, " ")
                    highlighted: modelData === picker.zone
                    onClicked: picker.zone = modelData
                }
            }
        }
    }
}
