// Nuke Update Notifier: how updates work today. MIT.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import Nuke.Ui

AppWindow {
    id: win
    property string problem
    width: 680
    height: 630
    minimumWidth: 380
    minimumHeight: 420
    title: qsTr("System Updates")

    Connections { target: Notifier; function onFailed(reason: string): void { win.problem = reason } }
    Shortcut { sequences: [StandardKey.Quit, StandardKey.Close, StandardKey.Cancel]; onActivated: win.close() }

    component Fact: GridLayout {
        id: fact
        property string iconName
        property string title
        property string text
        default property alias extra: more.data
        Layout.fillWidth: true
        columns: win.width > 560 ? 3 : 2
        columnSpacing: Theme.spaceL
        rowSpacing: Theme.spaceM
        AppIcon { Layout.alignment: Qt.AlignTop; name: fact.iconName; size: 40 }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.spaceXs
            AppText { Layout.fillWidth: true; role: "heading"; text: fact.title }
            AppText { Layout.fillWidth: true; muted: true; wrapMode: Text.Wrap; text: fact.text }
        }
        RowLayout { id: more; visible: children.length > 0; Layout.column: win.width > 560 ? 2 : 1; Layout.row: win.width > 560 ? 0 : 1 }
    }

    header: HeaderBar { title: qsTr("System Updates"); iconName: "nuke-update-notifier" }

    Flickable {
        id: flick
        anchors.fill: parent
        contentHeight: column.implicitHeight + 2 * Theme.spaceXl
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        T.ScrollBar.vertical: ThinScrollBar {}
        ColumnLayout {
            id: column
            x: Theme.spaceXl
            y: Theme.spaceXl
            width: flick.width - 2 * Theme.spaceXl
            spacing: Theme.spaceL
            BrandHero {
                Layout.fillWidth: true
                markSize: 88
                title: qsTr("Updates are coming")
                text: Notifier.news
            }
            Banner { Layout.fillWidth: true; visible: win.problem !== ""; kind: "error"; title: qsTr("The setting was not saved"); text: win.problem }
            Card {
                Layout.fillWidth: true
                padding: Theme.spaceXl
                ColumnLayout {
                    anchors.fill: parent
                    spacing: Theme.spaceL
                    Fact {
                        iconName: "nuke-software"
                        title: qsTr("Your apps")
                        text: qsTr("Apps from Flathub are updated in Nuke Software, on the Updates page.")
                        PushButton { visible: Programs.has("nuke-software"); variant: "primary"; text: qsTr("Open Nuke Software"); onClicked: Programs.start("nuke-software") }
                    }
                    Divider { Layout.fillWidth: true }
                    Fact {
                        iconName: "nuke-update-notifier"
                        title: OsInfo.prettyName
                        text: qsTr("The system itself stays as it was installed, and gets no security fixes by itself. Until 0.4, the way to a newer system is to install a newer release.")
                    }
                }
            }
            Card {
                Layout.fillWidth: true
                padding: Theme.spaceXl
                RowLayout {
                    anchors.fill: parent
                    spacing: Theme.spaceL
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Theme.spaceXs
                        AppText { Layout.fillWidth: true; role: "heading"; text: qsTr("Icon in the panel") }
                        AppText { Layout.fillWidth: true; muted: true; wrapMode: Text.Wrap; text: qsTr("A reminder with a shortcut to Nuke Software. It does not look for updates yet.") }
                    }
                    Toggle { checked: Notifier.iconShown; Accessible.name: qsTr("Icon in the panel"); onToggled: { win.problem = ""; Notifier.iconShown = checked } }
                }
            }
        }
    }
}
