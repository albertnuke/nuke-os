// Nuke Clock: the timer. MIT.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import Nuke.Ui

PageView {
    id: root
    required property Countdown countdown
    property bool over: false     // the time has run out, not yet seen

    // Hours, minutes or seconds, changed by buttons, wheel or arrow keys.
    component Wheel: ColumnLayout {
        id: wheel
        property string unit
        property int step
        property int value
        spacing: 0
        IconButton { Layout.alignment: Qt.AlignHCenter; iconName: "go-up-symbolic"; text: qsTr("More %1").arg(wheel.unit); autoRepeat: true; onClicked: root.countdown.add(wheel.step) }
        T.Control {
            id: digits
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 84
            implicitHeight: 64
            focusPolicy: Qt.StrongFocus
            Accessible.role: Accessible.SpinBox
            Accessible.name: wheel.value + " " + wheel.unit
            Keys.onUpPressed: root.countdown.add(wheel.step)
            Keys.onDownPressed: root.countdown.add(-wheel.step)
            contentItem: TimeText { horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; font.pixelSize: 54; text: String(wheel.value).padStart(2, "0") }
            background: Rectangle { radius: Theme.radiusControl; color: hover.hovered ? Theme.cardHover : Qt.alpha(Theme.cardHover, 0); FocusRing { visible: digits.visualFocus } }
            HoverHandler { id: hover }
            WheelHandler { onWheel: event => root.countdown.add(event.angleDelta.y > 0 ? wheel.step : -wheel.step) }
        }
        AppText { Layout.alignment: Qt.AlignHCenter; role: "caption"; muted: true; text: wheel.unit }
        IconButton { Layout.alignment: Qt.AlignHCenter; iconName: "go-down-symbolic"; text: qsTr("Fewer %1").arg(wheel.unit); autoRepeat: true; onClicked: root.countdown.add(-wheel.step) }
    }

    ColumnLayout {
        anchors.centerIn: parent
        width: Math.min(parent.width - 2 * Theme.spaceXl, 600)
        spacing: Theme.spaceXl
        Item {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: Math.min(360, root.height - 190)
            implicitHeight: implicitWidth
            ProgressRing {
                anchors.fill: parent
                thickness: 14
                ticks: root.countdown.started
                track: root.over ? Qt.alpha(Theme.success, 0.35) : Theme.dark ? Theme.card : Theme.border
                color: Theme.accent
                dot: Theme.accentInk
                value: root.countdown.started ? root.countdown.remaining / (root.countdown.seconds * 1000) : 0
            }
            Column {
                anchors.centerIn: parent
                visible: root.countdown.started || root.over
                spacing: Theme.spaceXs
                TimeText { anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: root.over || root.countdown.remaining < 3599001 ? 76 : 58; text: root.over ? "00:00" : root.countdown.text }
                AppText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    role: "heading"
                    color: root.over ? Theme.success : Theme.textMuted
                    text: root.over ? qsTr("Time is up") : root.countdown.running ? qsTr("of %1").arg(root.countdown.full) : qsTr("Paused")
                }
            }
            Row {
                anchors.centerIn: parent
                visible: !root.countdown.started && !root.over
                Wheel { unit: qsTr("hours"); step: 3600; value: Math.floor(root.countdown.seconds / 3600) }
                Wheel { unit: qsTr("minutes"); step: 60; value: Math.floor(root.countdown.seconds / 60) % 60 }
                Wheel { unit: qsTr("seconds"); step: 5; value: root.countdown.seconds % 60 }
            }
        }
        Flow {
            Layout.alignment: Qt.AlignHCenter
            Layout.maximumWidth: parent.width
            visible: !root.countdown.started && !root.over
            spacing: Theme.spaceS
            Repeater {
                model: [1, 3, 5, 10, 25, 60]
                PushButton { required property int modelData; text: qsTr("%1 min").arg(modelData); onClicked: root.countdown.seconds = modelData * 60 }
            }
        }
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: Theme.spaceM
            PushButton { visible: root.countdown.started; iconName: "nuke:reset"; text: qsTr("Cancel"); onClicked: root.countdown.reset() }
            PushButton {
                implicitWidth: 150
                variant: "primary"
                enabled: root.over || root.countdown.seconds > 0
                iconName: root.over ? "nuke:check" : root.countdown.running ? "nuke:pause" : "nuke:play"
                text: root.over ? qsTr("Done") : root.countdown.running ? qsTr("Pause") : root.countdown.started ? qsTr("Go on") : qsTr("Start")
                onClicked: if (root.over) root.over = false; else root.countdown.toggle()
            }
            PushButton { visible: root.countdown.started; iconName: "nuke:add"; text: qsTr("1 min"); onClicked: root.countdown.add(60) }
        }
    }
}
