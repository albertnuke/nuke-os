// Nuke Settings: colours, accent, motion, wallpaper. MIT.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import Nuke.Ui

SettingsPage {
    id: root
    required property Desktop desktop
    signal problem(string text)

    function choose(dark: bool): void {
        Theme.preference = dark ? "dark" : "light"
        if (!desktop.setDark(dark))
            problem(qsTr("The settings of GTK apps could not be written."))
    }

    SectionHeader { Layout.fillWidth: true; text: qsTr("Colours") }
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spaceL
        Repeater {
            model: [{ dark: true, name: qsTr("Dark") }, { dark: false, name: qsTr("Light") }]
            T.AbstractButton {
                id: look
                required property var modelData
                readonly property bool here: Theme.dark === modelData.dark
                Layout.fillWidth: true
                implicitHeight: 168
                hoverEnabled: true
                text: modelData.name
                Accessible.role: Accessible.RadioButton
                Accessible.name: text
                Accessible.checked: here
                onClicked: root.choose(modelData.dark)
                background: Rectangle {
                    radius: Theme.radiusCard
                    color: look.hovered ? Theme.cardHover : Theme.card
                    border.width: look.here ? 2 : 1
                    border.color: look.here ? Theme.accent : Theme.border
                    FocusRing { visible: look.visualFocus; targetRadius: Theme.radiusCard }
                }
                contentItem: Item {
                    // A small window in the kit's own colours of that variant.
                    ThemeSample { x: Theme.spaceM; y: Theme.spaceM; width: parent.width - 2 * Theme.spaceM; height: parent.height - 56; dark: look.modelData.dark }
                    RowLayout {
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: Theme.spaceM }
                        AppText { Layout.fillWidth: true; font.weight: Font.DemiBold; text: look.text }
                        AppIcon { visible: look.here; name: "object-select-symbolic"; size: 18; color: Theme.link }
                    }
                }
            }
        }
    }
    AppText {
        Layout.fillWidth: true
        Layout.topMargin: -Theme.spaceS
        role: "caption"
        muted: true
        wrapMode: Text.Wrap
        text: qsTr("Nuke apps change at once. GTK and Flatpak apps follow when they are next started. The dock, Files, Terminal and window title bars stay dark for now.")
    }

    SectionHeader { Layout.fillWidth: true; text: qsTr("Accent"); detail: Theme.currentAccent.label ?? "" }
    Card {
        Layout.fillWidth: true
        Flow {
            width: parent.width
            spacing: Theme.spaceL
            Repeater {
                model: Theme.accents
                T.AbstractButton {
                    id: swatch
                    required property var modelData
                    readonly property bool here: Theme.accentName === modelData.name
                    implicitWidth: 44
                    implicitHeight: 44
                    hoverEnabled: true
                    Accessible.role: Accessible.RadioButton
                    Accessible.name: modelData.label
                    Accessible.checked: here
                    onClicked: Theme.accentName = modelData.name
                    background: Rectangle {
                        radius: 22
                        color: "transparent"
                        border.width: swatch.here ? 2 : 0
                        border.color: swatch.modelData.accent
                        Rectangle {
                            anchors.centerIn: parent
                            width: swatch.here ? 32 : swatch.hovered ? 38 : 34
                            height: width
                            radius: width / 2
                            color: swatch.modelData.accent
                            Behavior on width { NumberAnimation { duration: Theme.motionNormal } }
                            AppIcon { anchors.centerIn: parent; visible: swatch.here; name: "object-select-symbolic"; size: 16; color: Theme.accentInk }
                        }
                        FocusRing { visible: swatch.visualFocus; targetRadius: 22 }
                    }
                    Tip { visible: swatch.hovered; text: swatch.modelData.label }
                }
            }
        }
    }

    Card {
        Layout.fillWidth: true
        RowLayout {
            anchors.fill: parent
            spacing: Theme.spaceL
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                AppText { Layout.fillWidth: true; font.weight: Font.DemiBold; text: qsTr("Reduce motion") }
                AppText { Layout.fillWidth: true; role: "caption"; muted: true; wrapMode: Text.Wrap; text: qsTr("Nuke apps show changes at once, without fades and movement.") }
            }
            Toggle { Accessible.name: qsTr("Reduce motion"); checked: Theme.reducedMotion; onToggled: Theme.reducedMotion = checked }
        }
    }

    SectionHeader { Layout.fillWidth: true; visible: papers.visible; text: qsTr("Wallpaper") }
    RowLayout {
        id: papers
        Layout.fillWidth: true
        visible: root.desktop.wallpapers.length > 0 && Programs.has("pcmanfm-qt")
        spacing: Theme.spaceM
        Repeater {
            model: root.desktop.wallpapers
            T.AbstractButton {
                id: paper
                required property var modelData
                readonly property bool here: root.desktop.wallpaper === modelData.path
                Layout.fillWidth: true
                implicitHeight: width * 9 / 16 + 30
                hoverEnabled: true
                text: modelData.name
                Accessible.role: Accessible.RadioButton
                Accessible.checked: here
                onClicked: root.desktop.setWallpaper(modelData.path)
                contentItem: Item {
                    Rectangle {
                        width: parent.width
                        height: width * 9 / 16
                        radius: Theme.radiusControl
                        color: Theme.field
                        border.width: paper.here ? 2 : paper.hovered || paper.visualFocus ? 1 : 0
                        border.color: paper.here ? Theme.accent : Theme.textMuted
                        Image {
                            anchors.fill: parent
                            anchors.margins: paper.here ? 5 : 2
                            asynchronous: true
                            fillMode: Image.PreserveAspectCrop
                            sourceSize.width: 480
                            source: paper.modelData.url
                        }
                    }
                    AppText { anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter } role: "caption"; muted: !paper.here; text: paper.text }
                }
            }
        }
    }

    Tools {
        tools: [
            { program: "pcmanfm-qt", args: ["--profile=lxqt", "--desktop-pref=general"], icon: "preferences-desktop-wallpaper", title: qsTr("Desktop"), text: qsTr("Your own wallpaper, icons and fonts on the desktop") },
            { program: "lxqt-config-appearance", icon: "preferences-desktop-theme", title: qsTr("Icons, fonts and cursor"), text: qsTr("For the dock, Files and other Qt programs") }
        ]
    }

    LayoutCard { Layout.fillWidth: true }

    component ThemeSample: Rectangle {
        id: sample
        property bool dark
        readonly property var ink: Theme.variant(dark)
        radius: Theme.radiusControl
        color: ink.window
        border.color: ink.border
        clip: true
        Rectangle { x: 8; y: 8; width: parent.width * 0.26; height: parent.height - 16; radius: 5; color: sample.ink.card; border.color: sample.ink.border
            Column { x: 7; y: 9; spacing: 7
                Repeater { model: 4
                    Rectangle { required property int index; width: sample.width * (index === 0 ? 0.18 : 0.14); height: 5; radius: 2.5; color: index === 0 ? Theme.accent : sample.ink.textMuted; opacity: index === 0 ? 1 : 0.5 } } } }
        Rectangle { x: parent.width * 0.26 + 16; y: 8; width: parent.width - x - 8; height: parent.height - 16; radius: 5; color: sample.ink.card; border.color: sample.ink.border
            Rectangle { x: 10; y: 11; width: parent.width * 0.45; height: 7; radius: 3.5; color: sample.ink.text }
            Rectangle { x: 10; y: 27; width: parent.width * 0.7; height: 5; radius: 2.5; color: sample.ink.textMuted; opacity: 0.6 }
            Rectangle { x: 10; y: 38; width: parent.width * 0.6; height: 5; radius: 2.5; color: sample.ink.textMuted; opacity: 0.6 }
            Rectangle { anchors { right: parent.right; bottom: parent.bottom; margins: 9 } width: 46; height: 16; radius: 5; color: Theme.accent } }
    }
}
