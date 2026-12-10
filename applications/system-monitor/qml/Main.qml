// Nuke System Monitor. MIT.
import QtQuick
import QtQuick.Layouts
import Nuke.Ui

AppWindow {
    id: win
    property int page: 0
    readonly property list<string> pages: [qsTr("Overview"), qsTr("Processes"), qsTr("Network"), qsTr("Disks")]
    readonly property bool narrow: width < 640

    width: 980
    height: 720
    title: qsTr("System Monitor")

    Monitor { id: monitor }

    Shortcut { sequences: [StandardKey.Quit]; onActivated: win.close() }
    Shortcut { sequences: [StandardKey.Find]; onActivated: { win.page = 1; processes.find() } }
    Shortcut { sequence: "Ctrl+Tab"; onActivated: win.page = (win.page + 1) % 4 }

    header: Column {
        HeaderBar {
            width: parent.width
            iconName: "nuke-system-monitor"
            title: win.title
            subtitle: qsTr("%1  ·  up %2").arg(OsInfo.prettyName).arg(monitor.uptime)
            SegmentedControl {
                visible: !win.narrow
                options: win.pages
                currentIndex: win.page
                onActivated: index => win.page = index
            }
        }
        Item {
            visible: win.narrow
            width: parent.width
            height: 52
            SegmentedControl {
                anchors.centerIn: parent
                options: win.pages
                currentIndex: win.page
                onActivated: index => win.page = index
            }
        }
    }

    OverviewView { anchors.fill: parent; current: win.page === 0; monitor: monitor; onOpenPage: page => win.page = page }
    ProcessesView { id: processes; anchors.fill: parent; current: win.page === 1 }
    NetworkView { anchors.fill: parent; current: win.page === 2; monitor: monitor }
    DisksView { anchors.fill: parent; current: win.page === 3; monitor: monitor }
}
