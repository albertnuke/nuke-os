// Nuke Clock: one place, with a face as light as its sky. MIT.
import QtQuick
import QtQuick.Layouts
import Nuke.Ui

Card {
    id: root
    required property string zone
    required property WorldClock clock
    readonly property var here: { clock.revision; return clock.at(zone) }
    padding: Theme.spaceL
    HoverHandler { id: hover }
    RowLayout {
        anchors.fill: parent
        spacing: Theme.spaceL
        Dial {
            implicitWidth: 76
            implicitHeight: 76
            hour: root.here.hour
            minute: root.here.minute
            face: root.here.light ? Theme.variant(false).window : Theme.heroNightBottom
            ink: root.here.light ? Theme.variant(false).text : Theme.heroInk
            Rectangle { anchors.fill: parent; radius: width / 2; color: "transparent"; border.color: Theme.border }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            AppText { Layout.fillWidth: true; role: "heading"; text: root.here.city }
            AppText { Layout.fillWidth: true; role: "caption"; muted: true; text: root.here.day + "  ·  " + root.here.difference }
            RowLayout {
                spacing: Theme.spaceXs
                TimeText { font.pixelSize: 30; font.weight: Font.Normal; text: root.here.time }
                AppText { Layout.alignment: Qt.AlignBottom; Layout.bottomMargin: 5; visible: text !== ""; muted: true; text: root.here.suffix }
            }
        }
        ColumnLayout {
            Layout.alignment: Qt.AlignTop
            spacing: 0
            opacity: hover.hovered || remove.activeFocus || up.activeFocus ? 1 : 0.35
            Behavior on opacity { NumberAnimation { duration: Theme.motionNormal } }
            IconButton { id: remove; iconName: "nuke:close"; text: qsTr("Remove %1").arg(root.here.city); onClicked: root.clock.remove(root.zone) }
            IconButton { id: up; visible: root.clock.places.indexOf(root.zone) > 0; iconName: "go-up-symbolic"; text: qsTr("Move %1 forward").arg(root.here.city); onClicked: root.clock.move(root.zone, -1) }
        }
    }
}
