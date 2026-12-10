// Nuke Welcome Center. MIT.
import QtQuick
import QtQuick.Layouts
import Nuke.Ui

AppWindow {
    id: win
    property string page: "home"
    property string problem
    readonly property var titles: ({ home: "", apps: qsTr("Get apps"), guide: qsTr("Getting started"), credits: qsTr("Credits") })

    width: 900
    height: 640
    title: page === "home" ? qsTr("Welcome to Nuke OS") : titles[page]
    onClosing: welcome.remember()

    Welcome { id: welcome }
    Connections {
        target: Programs
        function onFailed(program: string): void { win.problem = program }
    }

    Shortcut { sequences: [StandardKey.Quit]; onActivated: win.close() }
    Shortcut { sequences: [StandardKey.Cancel, StandardKey.Back]; enabled: win.page !== "home"; onActivated: win.page = "home" }

    header: HeaderBar {
        visible: win.page !== "home"
        height: visible ? implicitHeight : 0
        title: win.titles[win.page] ?? ""
        backVisible: true
        onBack: win.page = "home"
    }

    HomeView {
        anchors.fill: parent
        current: win.page === "home"
        welcome: welcome
        problem: win.problem
        onOpenPage: page => win.page = page
        onRun: program => { win.problem = ""; Programs.start(program) }
    }
    AppsView { anchors.fill: parent; current: win.page === "apps" }
    GuideView { anchors.fill: parent; current: win.page === "guide"; welcome: welcome }
    CreditsView { anchors.fill: parent; current: win.page === "credits" }

    footer: Rectangle {
        visible: win.page === "home"
        implicitHeight: visible ? 64 : 0
        height: implicitHeight
        color: Theme.window
        Divider { anchors { left: parent.left; right: parent.right; top: parent.top } }
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theme.spaceXl
            anchors.rightMargin: Theme.spaceXl
            spacing: Theme.spaceS
            // (The live system's home folder lives in memory: the choice
            // would not be kept.)
            Toggle {
                visible: !welcome.live
                text: win.width < 560 ? qsTr("Show at login") : qsTr("Show this window at every login")
                checked: welcome.showAtLogin
                onToggled: welcome.showAtLogin = checked
            }
            Item { Layout.fillWidth: true }
            PushButton { text: qsTr("Credits"); onClicked: win.page = "credits" }
            PushButton { text: qsTr("Close"); onClicked: win.close() }
        }
    }
}
