// Nuke Settings. MIT.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Nuke.Ui

AppWindow {
    id: win
    property string page
    property string problem
    readonly property bool narrow: width < 720
    readonly property var pages: [
        { key: "appearance", title: qsTr("Appearance"), icon: "preferences-desktop-theme", keywords: qsTr("dark light theme colour accent motion animation wallpaper background font icons dock panel layout reset default") },
        { key: "display", title: qsTr("Displays"), icon: "preferences-desktop-display", keywords: qsTr("screen monitor resolution scale brightness") },
        { key: "network", title: qsTr("Network"), icon: "preferences-system-network", keywords: qsTr("wifi wi-fi wireless ethernet internet vpn address") },
        { key: "sound", title: qsTr("Sound and notifications"), icon: "multimedia-volume-control", keywords: qsTr("volume audio microphone speaker headphones messages") },
        { key: "keyboard", title: qsTr("Keyboard and mouse"), icon: "preferences-desktop-keyboard", keywords: qsTr("layout shortcuts keys touchpad pointer cursor input") },
        { key: "power", title: qsTr("Power"), icon: "preferences-system-power-management", keywords: qsTr("battery suspend sleep lid idle lock shut down") },
        { key: "users", title: qsTr("Users"), icon: "system-users", keywords: qsTr("account password name administrator login") },
        { key: "time", title: qsTr("Date, time and language"), icon: "preferences-system-time", keywords: qsTr("clock zone region locale format") },
        { key: "apps", title: qsTr("Apps and startup"), icon: "applications-all", keywords: qsTr("default programs file types autostart session software install") },
        { key: "about", title: qsTr("About"), icon: "lxqt-about", keywords: qsTr("version system information kernel memory processor computer credits") }
    ]

    width: 1040
    height: 720
    title: qsTr("Settings")
    Component.onCompleted: if (!pages.some(p => p.key === page)) page = narrow ? "" : "appearance"
    onNarrowChanged: if (!narrow && page === "") page = "appearance"
    onPageChanged: problem = ""

    SystemInfo { id: system }
    Desktop { id: desktop; onWallpaperFailed: win.problem = qsTr("The desktop did not change its wallpaper.") }
    Connections {
        target: Programs
        function onFailed(program: string): void { win.problem = qsTr("%1 did not start.").arg(program) }
    }
    Timer { interval: 5000; repeat: true; running: win.page === "network" || win.page === "power"; onTriggered: system.refresh() }

    Shortcut { sequences: [StandardKey.Quit]; onActivated: win.close() }
    Shortcut { sequences: [StandardKey.Find]; onActivated: { if (win.narrow) win.page = ""; sidebar.find() } }
    Shortcut { sequences: [StandardKey.Cancel, StandardKey.Back]; enabled: win.narrow && win.page !== ""; onActivated: win.page = "" }

    header: HeaderBar {
        visible: win.narrow && win.page !== ""
        height: visible ? implicitHeight : 0
        title: win.pages.find(p => p.key === win.page)?.title ?? ""
        backVisible: true
        onBack: win.page = ""
    }

    Rectangle {
        id: side
        visible: !win.narrow || win.page === ""
        width: win.narrow ? parent.width : 284
        height: parent.height
        color: win.narrow ? Theme.window : Qt.tint(Theme.window, Qt.alpha(Theme.field, Theme.dark ? 0.55 : 0.6))
        Sidebar {
            id: sidebar
            anchors.fill: parent
            pages: win.pages
            current: win.page
            onChosen: page => win.page = page
        }
        Rectangle { visible: !win.narrow; anchors.right: parent.right; width: 1; height: parent.height; color: Theme.border }
    }

    Item {
        anchors { left: win.narrow ? parent.left : side.right; right: parent.right; top: parent.top; bottom: parent.bottom }
        visible: win.page !== ""
        clip: true
        AppearancePage { anchors.fill: parent; current: win.page === "appearance"; desktop: desktop; title: win.narrow ? "" : qsTr("Appearance"); onProblem: text => win.problem = text }
        DisplayPage { anchors.fill: parent; current: win.page === "display"; title: win.narrow ? "" : qsTr("Displays") }
        NetworkPage { anchors.fill: parent; current: win.page === "network"; system: system; title: win.narrow ? "" : qsTr("Network") }
        SoundPage { anchors.fill: parent; current: win.page === "sound"; title: win.narrow ? "" : qsTr("Sound and notifications") }
        KeyboardPage { anchors.fill: parent; current: win.page === "keyboard"; title: win.narrow ? "" : qsTr("Keyboard and mouse") }
        PowerPage { anchors.fill: parent; current: win.page === "power"; system: system; title: win.narrow ? "" : qsTr("Power") }
        UsersPage { anchors.fill: parent; current: win.page === "users"; system: system; title: win.narrow ? "" : qsTr("Users") }
        TimePage { anchors.fill: parent; current: win.page === "time"; title: win.narrow ? "" : qsTr("Date, time and language"); onProblem: text => win.problem = text }
        AppsPage { anchors.fill: parent; current: win.page === "apps"; title: win.narrow ? "" : qsTr("Apps and startup") }
        AboutPage { anchors.fill: parent; current: win.page === "about"; system: system }
        Banner {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: Theme.spaceL }
            z: 5
            visible: win.problem !== ""
            kind: "error"
            text: win.problem
            actionText: qsTr("Close")
            onAction: win.problem = ""
        }
    }
}
