// Nuke Screenshot: one screen's still picture, to draw a rectangle on. MIT.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Window
import Nuke.Ui

Window {
    id: win
    required property int index
    required property url modelData
    property point from
    property point to
    property bool drawn: false
    readonly property rect area: Qt.rect(Math.min(from.x, to.x), Math.min(from.y, to.y),
                                         Math.abs(to.x - from.x), Math.abs(to.y - from.y))
    readonly property color shade: Qt.alpha("black", 0.55)   // neutral, as the picture below has any colour
    signal selected(int index, rect part)
    signal cancelled()

    screen: Application.screens[index] ?? null
    visibility: Window.FullScreen
    flags: Qt.Window | Qt.FramelessWindowHint
    title: qsTr("Select a part of the screen")
    color: "black"
    Component.onCompleted: requestActivate()

    Image {
        id: still
        anchors.fill: parent
        source: win.modelData
        cache: false
        focus: true
        Keys.onEscapePressed: win.cancelled()
    }

    // Everything outside the rectangle is dimmed.
    Rectangle { color: win.shade; width: parent.width; height: win.drawn ? win.area.y : parent.height }
    Rectangle { color: win.shade; visible: win.drawn; y: win.area.y + win.area.height; width: parent.width; height: parent.height - y }
    Rectangle { color: win.shade; visible: win.drawn; y: win.area.y; width: win.area.x; height: win.area.height }
    Rectangle { color: win.shade; visible: win.drawn; x: win.area.x + win.area.width; y: win.area.y; width: parent.width - x; height: win.area.height }

    Rectangle {
        visible: win.drawn
        x: win.area.x - 2
        y: win.area.y - 2
        width: win.area.width + 4
        height: win.area.height + 4
        color: "transparent"
        border.width: 2
        border.color: Theme.accent
    }
    // The size, in the picture's own pixels.
    Rectangle {
        visible: win.drawn && win.area.width > 0
        x: Math.max(4, Math.min(parent.width - width - 4, win.area.x + (win.area.width - width) / 2))
        y: win.area.y + win.area.height + 10 + height < parent.height ? win.area.y + win.area.height + 10 : win.area.y + win.area.height - height - 10
        width: sizeText.implicitWidth + 2 * Theme.spaceM
        height: 28
        radius: Theme.radiusControl
        color: Theme.accent
        AppText {
            id: sizeText
            anchors.centerIn: parent
            color: Theme.accentInk
            font.weight: Font.DemiBold
            text: "%1 × %2".arg(Math.round(win.area.width / win.width * still.implicitWidth)).arg(Math.round(win.area.height / win.height * still.implicitHeight))
        }
    }

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: Theme.spaceXxl
        visible: !win.drawn
        width: hint.implicitWidth + 2 * Theme.spaceL
        height: 44
        radius: Theme.radiusCard
        color: Theme.card
        border.color: Theme.border
        Shadow { z: -1 }
        Row {
            id: hint
            anchors.centerIn: parent
            spacing: Theme.spaceM
            AppIcon { anchors.verticalCenter: parent.verticalCenter; name: "nuke:region"; size: 20; color: Theme.link }
            AppText { text: qsTr("Drag to select a part of the screen") }
            AppText { muted: true; text: qsTr("Esc cancels") }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.CrossCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onPressed: mouse => {
            if (mouse.button === Qt.RightButton)
                return win.cancelled()
            win.from = win.to = Qt.point(mouse.x, mouse.y)
            win.drawn = true
        }
        onPositionChanged: mouse => win.to = Qt.point(Math.max(0, Math.min(win.width, mouse.x)), Math.max(0, Math.min(win.height, mouse.y)))
        onReleased: {
            if (!win.drawn)
                return
            // A click without a drag starts over.
            if (win.area.width < 4 || win.area.height < 4)
                win.drawn = false
            else
                win.selected(win.index, Qt.rect(win.area.x / win.width, win.area.y / win.height,
                                                win.area.width / win.width, win.area.height / win.height))
        }
    }
}
