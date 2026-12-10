// Nuke Screenshot: what to capture and when. MIT.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import Nuke.Ui

Item {
    id: root
    required property Capture capture
    property string mode: "screen"
    property string windowId
    property int seconds: 0
    readonly property var delays: [0, 3, 5, 10]
    readonly property bool ready: capture.available && (mode !== "window" || windowId !== "")
    signal take(string mode, string windowId, int seconds)

    onModeChanged: if (mode === "window") capture.refreshWindows()

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theme.spaceXl
        spacing: Theme.spaceL

        Banner {
            Layout.fillWidth: true
            visible: !root.capture.available
            kind: "error"
            title: qsTr("Screenshots are not possible")
            text: qsTr("The program “grim”, which reads the screen on Wayland, is not installed.")
        }
        Banner {
            Layout.fillWidth: true
            visible: root.capture.error !== ""
            kind: "error"
            title: qsTr("No picture was taken")
            text: root.capture.error
        }

        SectionHeader { Layout.fillWidth: true; text: qsTr("What to capture") }
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spaceM
            Repeater {
                model: [
                    { mode: "screen", icon: "nuke:screen", text: qsTr("Whole screen"), detail: qsTr("Every monitor") },
                    { mode: "window", icon: "nuke:window", text: qsTr("Window"),
                      detail: root.capture.windowsAvailable ? qsTr("Pick one from a list") : qsTr("Not offered by this desktop") },
                    { mode: "region", icon: "nuke:region", text: qsTr("Part of the screen"), detail: qsTr("Draw a rectangle") }
                ]
                ActionTile {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.fillHeight: true
                    vertical: true
                    iconSize: 44
                    topPadding: Theme.spaceXl
                    bottomPadding: Theme.spaceXl
                    iconName: modelData.icon
                    text: modelData.text
                    subtitle: modelData.detail
                    checked: root.mode === modelData.mode
                    enabled: modelData.mode !== "window" || root.capture.windowsAvailable
                    Accessible.role: Accessible.RadioButton
                    onClicked: root.mode = modelData.mode
                    onDoubleClicked: if (root.ready) root.take(root.mode, root.windowId, root.seconds)
                }
            }
        }

        Card {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.mode === "window"
            padding: Theme.spaceS
            ListView {
                id: list
                anchors.fill: parent
                clip: true
                spacing: 2
                boundsBehavior: Flickable.StopAtBounds
                model: root.capture.windows
                T.ScrollBar.vertical: ThinScrollBar {}
                delegate: ListRow {
                    required property var modelData
                    width: ListView.view.width
                    iconName: modelData.icon
                    text: modelData.title
                    subtitle: modelData.app
                    highlighted: modelData.id === root.windowId
                    onClicked: root.windowId = modelData.id
                    onDoubleClicked: root.take("window", modelData.id, root.seconds)
                }
                AppText {
                    anchors.centerIn: parent
                    visible: list.count === 0
                    muted: true
                    text: qsTr("No other window is open.")
                }
            }
        }

        Card {
            Layout.fillWidth: true
            RowLayout {
                anchors.fill: parent
                spacing: Theme.spaceM
                AppIcon { name: "nuke:clock"; size: 20; color: Theme.textMuted }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    AppText { Layout.fillWidth: true; text: qsTr("Delay"); font.weight: Font.Medium }
                    AppText {
                        Layout.fillWidth: true
                        role: "caption"
                        muted: true
                        text: qsTr("Time to open a menu first")
                    }
                }
                SegmentedControl {
                    options: [qsTr("None"), qsTr("3 s"), qsTr("5 s"), qsTr("10 s")]
                    currentIndex: root.delays.indexOf(root.seconds)
                    onActivated: index => root.seconds = root.delays[index]
                }
            }
        }

        Item { Layout.fillHeight: true; visible: root.mode !== "window" }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spaceM
            AppText {
                Layout.fillWidth: true
                role: "caption"
                muted: true
                wrapMode: Text.Wrap
                text: qsTr("Print captures the screen at any time, Shift+Print a part of it.")
            }
            PushButton {
                variant: "primary"
                text: qsTr("Take screenshot")
                enabled: root.ready && !root.capture.busy
                onClicked: root.take(root.mode, root.windowId, root.seconds)
            }
        }
    }
}
