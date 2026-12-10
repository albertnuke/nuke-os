// Nuke Welcome: who made this. MIT.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Nuke.Ui

PageView {
    id: root

    ArtItem {
        anchors.fill: parent
        anchors.margins: Theme.spaceXl
        source: "qrc:/qt/qml/Nuke/Ui/art/ion-night.svg"
        radius: Theme.radiusHero
        sphereAt: root.width < 600 ? 1.2 : 0.76
        shade: Theme.heroNightBottom
    }
    ColumnLayout {
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
        anchors.leftMargin: root.width < 600 ? 48 : 80
        anchors.rightMargin: root.width < 600 ? 48 : root.width * 0.48
        spacing: Theme.spaceL

        Image {
            source: "qrc:/qt/qml/Nuke/Ui/art/mark.svg"
            sourceSize: Qt.size(112, 112)
            Accessible.ignored: true
        }
        Image {
            source: "qrc:/qt/qml/Nuke/Ui/art/wordmark.svg"
            sourceSize.height: 40
            Accessible.role: Accessible.Graphic
            Accessible.name: "Nuke OS"
        }
        Row {
            spacing: 0
            AppText { id: made; role: "title"; font.pixelSize: 32; color: Theme.heroInk; text: qsTr("Made by") + " " }
            AppText {
                id: albert
                role: "title"
                font.pixelSize: 32
                font.underline: hover.hovered || activeFocus
                color: hover.hovered ? Theme.heroInk : Theme.heroInkMuted
                text: "Albert"
                activeFocusOnTab: true
                Accessible.role: Accessible.Link
                Accessible.name: text
                Accessible.onPressAction: open()
                Keys.onReturnPressed: open()
                Keys.onSpacePressed: open()
                function open(): void { Qt.openUrlExternally("https://github.com/albertnuke") }
                HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: albert.open() }
                Tip { visible: hover.hovered; text: "https://github.com/albertnuke" }
                Rectangle {
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                    height: 2
                    radius: 1
                    color: parent.color
                    visible: !albert.font.underline
                    opacity: 0.55
                }
            }
        }
        AppText {
            Layout.fillWidth: true
            color: Theme.heroInkMuted
            wrapMode: Text.Wrap
            lineHeight: 1.35
            text: qsTr("Nuke OS stands on the work of many others: Linux, Linux From Scratch, LXQt, labwc, Qt, Flatpak and hundreds of free software projects.")
        }
    }
}
