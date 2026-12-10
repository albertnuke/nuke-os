// Nuke Clock: the time here and elsewhere. MIT.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import Nuke.Ui

PageView {
    id: root
    required property WorldClock clock
    signal choose()
    readonly property var here: { clock.revision; return clock.at(clock.here) }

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

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 232
                radius: Theme.radiusHero
                gradient: Gradient {
                    GradientStop { position: 0; color: root.here.light ? Theme.heroDayTop : Theme.heroNightTop }
                    GradientStop { position: 1; color: root.here.light ? Theme.heroDayBottom : Theme.heroNightBottom }
                }
                Orbits {
                    anchors.fill: parent
                    visible: face.visible
                    radius: parent.radius
                    centre: Qt.point(face.x + face.width / 2, face.y + face.height / 2)
                    color: Qt.alpha(Theme.heroInk, 0.11)
                }
                Dial {
                    id: face
                    anchors { right: parent.right; rightMargin: Theme.spaceXxl; verticalCenter: parent.verticalCenter }
                    visible: root.width > 520
                    width: 176
                    height: 176
                    hour: root.here.hour
                    minute: root.here.minute
                    second: root.here.second
                    minuteMarks: true
                    face: Qt.alpha(Theme.heroInk, 0.12)
                    ink: Theme.heroInk
                    accent: Theme.heroWarm
                }
                Column {
                    anchors { left: parent.left; leftMargin: Theme.spaceXxl; verticalCenter: parent.verticalCenter }
                    spacing: Theme.spaceXs
                    AppText { role: "heading"; color: Theme.heroInkMuted; text: root.here.city }
                    Row {
                        spacing: Theme.spaceS
                        TimeText { id: big; font.pixelSize: 84; color: Theme.heroInk; text: root.here.time }
                        AppText { anchors.baseline: big.baseline; visible: text !== ""; role: "title"; color: Theme.heroInkMuted; text: root.here.suffix }
                    }
                    AppText { role: "heading"; font.weight: Font.Medium; color: Theme.heroInk; text: root.here.date }
                }
            }

            GridLayout {
                id: grid
                Layout.fillWidth: true
                visible: root.clock.places.length > 0
                columns: Math.max(1, Math.floor((column.width + Theme.spaceM) / 320))
                columnSpacing: Theme.spaceM
                rowSpacing: Theme.spaceM
                Repeater {
                    model: root.clock.places
                    CityCard { required property string modelData; Layout.fillWidth: true; Layout.preferredWidth: 1; zone: modelData; clock: root.clock }
                }
            }
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 230
                visible: root.clock.places.length === 0
                Column {
                    anchors.centerIn: parent
                    width: Math.min(parent.width, 420)
                    spacing: Theme.spaceM
                    Image { anchors.horizontalCenter: parent.horizontalCenter; source: "qrc:/qt/qml/Nuke/Ui/art/mark.svg"; sourceSize: Qt.size(64, 64); Accessible.ignored: true }
                    AppText { width: parent.width; horizontalAlignment: Text.AlignHCenter; role: "heading"; text: qsTr("What time is it elsewhere?") }
                    AppText { width: parent.width; horizontalAlignment: Text.AlignHCenter; muted: true; wrapMode: Text.Wrap; text: qsTr("Add the cities of friends, family and colleagues.") }
                    PushButton { anchors.horizontalCenter: parent.horizontalCenter; variant: "primary"; iconName: "nuke:add"; text: qsTr("Add a city"); onClicked: root.choose() }
                }
            }
        }
    }
}
