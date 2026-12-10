// Nuke Clock. MIT.
import QtQuick
import QtQuick.Layouts
import Nuke.Ui

AppWindow {
    id: win
    property int view: 0           // world, timer, stopwatch
    property bool leaving: false

    width: 860
    height: 640
    minimumWidth: 380
    minimumHeight: 460
    title: countdown.started ? countdown.text + " – " + qsTr("Clock") : qsTr("Clock")
    // A timer that runs needs the program.
    onClosing: close => {
        if (countdown.running && !leaving) {
            close.accepted = false
            ask.open()
        }
    }

    WorldClock { id: world }
    Stopwatch { id: watch }
    Alert { id: alert }
    Countdown {
        id: countdown
        onFinished: {
            win.view = 1
            timer.over = true
            alert.show(qsTr("Time is up"), qsTr("The timer of %1 has ended.").arg(full))
            win.show()
            win.raise()
            win.requestActivate()
        }
    }
    CitySheet { id: cities; clock: world }
    Sheet {
        id: ask
        title: qsTr("The timer is still running")
        text: qsTr("It ends with this window. Minimize the window to let it run.")
        actionText: qsTr("Stop and close")
        cancelText: qsTr("Keep it running")
        destructive: true
        onAccepted: { win.leaving = true; win.close() }
    }

    Shortcut { sequences: [StandardKey.Quit]; onActivated: win.close() }
    Shortcut { sequence: "Ctrl+1"; onActivated: win.view = 0 }
    Shortcut { sequence: "Ctrl+2"; onActivated: win.view = 1 }
    Shortcut { sequence: "Ctrl+3"; onActivated: win.view = 2 }
    Shortcut { sequences: [StandardKey.New]; enabled: win.view === 0; onActivated: cities.open() }
    Shortcut { sequence: "L"; enabled: win.view === 2; onActivated: watch.lap() }

    header: HeaderBar {
        title: qsTr("Clock")
        iconName: "nuke-clock"
        SegmentedControl { options: [qsTr("World"), qsTr("Timer"), qsTr("Stopwatch")]; currentIndex: win.view; onActivated: index => win.view = index }
        IconButton { visible: win.view === 0; iconName: "nuke:add"; text: qsTr("Add a city"); onClicked: cities.open() }
    }
    WorldView { anchors.fill: parent; current: win.view === 0; clock: world; onChoose: cities.open() }
    TimerView { id: timer; anchors.fill: parent; current: win.view === 1; countdown: countdown }
    StopwatchView { anchors.fill: parent; current: win.view === 2; watch: watch }
}
