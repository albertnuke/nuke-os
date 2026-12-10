// Nuke.Ui. MIT.
import QtQuick
import QtQuick.Layouts

// The Nuke OS banner: the wallpaper's ion artwork behind the mark, the
// wordmark, a title and a line of text. Extra items go below the text.
Rectangle {
    id: root
    property string title
    property string text
    property int markSize: 104
    default property alias extra: more.data
    readonly property bool wide: width > 620

    implicitWidth: 640
    implicitHeight: Math.max(200, body.implicitHeight + 2 * Theme.spaceXl)
    radius: Theme.radiusHero
    color: Theme.heroNightBottom

    // The artwork has the hero's round corners (src/artitem.h).
    ArtItem {
        id: art
        anchors.fill: parent
        source: "qrc:/qt/qml/Nuke/Ui/art/ion-night.svg"
        radius: root.radius
        sphereAt: root.wide ? 0.82 : 1.08
        shade: Theme.heroNightBottom
    }
    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: "transparent"
        border.color: Qt.alpha(Theme.heroInk, 0.14)
    }

    RowLayout {
        id: body
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
        anchors.leftMargin: Theme.spaceXxl
        anchors.rightMargin: root.wide ? root.width * 0.40 : Theme.spaceXl
        spacing: Theme.spaceXl
        Image {
            Layout.alignment: Qt.AlignVCenter
            visible: root.width > 460
            source: "qrc:/qt/qml/Nuke/Ui/art/mark.svg"
            sourceSize: Qt.size(root.markSize, root.markSize)
            Accessible.ignored: true
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.spaceS
            Image {
                source: "qrc:/qt/qml/Nuke/Ui/art/wordmark.svg"
                sourceSize.height: 30
                Accessible.role: Accessible.Graphic
                Accessible.name: "Nuke OS"
            }
            AppText {
                Layout.fillWidth: true
                visible: text !== ""
                role: "title"
                color: Theme.heroInk
                wrapMode: Text.Wrap
                text: root.title
            }
            AppText {
                Layout.fillWidth: true
                visible: text !== ""
                color: Theme.heroInkMuted
                wrapMode: Text.Wrap
                lineHeight: 1.25
                text: root.text
            }
            ColumnLayout {
                id: more
                Layout.fillWidth: true
                Layout.topMargin: children.length > 0 ? Theme.spaceXs : 0
                spacing: Theme.spaceS
            }
        }
    }
}
