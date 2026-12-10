// Nuke Calendar. MIT.
import QtQuick
import QtQuick.Layouts
import Nuke.Ui

AppWindow {
    id: win
    property int view: 0           // month, week, day
    property string date: Dates.today
    property string importPath
    property string noteKind
    property string noteTitle
    property string noteText
    readonly property bool narrow: width < 700

    function say(kind: string, title: string, text: string): void { noteKind = kind; noteTitle = title; noteText = text }
    function move(by: int): void { date = view === 0 ? Dates.addMonths(date, by) : Dates.addDays(date, view === 1 ? 7 * by : by) }

    width: 1080
    height: 740
    title: qsTr("Calendar")
    Component.onCompleted: {
        date = Dates.today   // a day, not "always today"
        if (importPath !== "")
            store.importFile(importPath)
    }

    Store {
        id: store
        onDone: (title, text) => win.say("success", title, text)
        onFailed: (title, text) => win.say("error", title, text)
    }
    EventSheet { id: editor; store: store }
    ImportSheet { id: files; store: store }

    Shortcut { sequences: [StandardKey.Quit]; onActivated: win.close() }
    Shortcut { sequences: [StandardKey.New]; onActivated: editor.create(win.date, "") }
    Shortcut { sequence: "PgUp"; onActivated: win.move(-1) }
    Shortcut { sequence: "PgDown"; onActivated: win.move(1) }
    Shortcut { sequences: ["Home", "T"]; enabled: !editor.visible && !files.visible; onActivated: win.date = Dates.today }
    Shortcut { sequence: "Ctrl+1"; onActivated: win.view = 0 }
    Shortcut { sequence: "Ctrl+2"; onActivated: win.view = 1 }
    Shortcut { sequence: "Ctrl+3"; onActivated: win.view = 2 }

    header: Column {
        HeaderBar {
            width: parent.width
            title: win.view === 0 ? Dates.format(win.date, "MMMM yyyy")
                 : win.view === 2 ? Dates.format(win.date, win.narrow ? "d MMMM" : "dddd d MMMM yyyy")
                 : Dates.format(Dates.weekStart(win.date), "d MMM") + " – " + Dates.format(Dates.addDays(Dates.weekStart(win.date), 6), "d MMM yyyy")
            subtitle: win.view === 1 ? qsTr("Week %1").arg(Dates.week(win.date)) : ""
            iconName: "nuke-calendar"
            IconButton { iconName: "go-previous-symbolic"; text: qsTr("Earlier"); onClicked: win.move(-1) }
            PushButton { text: qsTr("Today"); enabled: win.date !== Dates.today; onClicked: win.date = Dates.today }
            IconButton { iconName: "go-next-symbolic"; text: qsTr("Later"); onClicked: win.move(1) }
            SegmentedControl { visible: !win.narrow; Layout.leftMargin: Theme.spaceS; options: [qsTr("Month"), qsTr("Week"), qsTr("Day")]; currentIndex: win.view; onActivated: index => win.view = index }
            IconButton { visible: !win.narrow; iconName: "nuke:save"; text: qsTr("Import and export"); onClicked: files.open() }
            PushButton { visible: !win.narrow; variant: "primary"; iconName: "list-add-symbolic"; text: qsTr("New event"); onClicked: editor.create(win.date, "") }
        }
        RowLayout {
            visible: win.narrow
            width: parent.width
            height: 52
            Item { Layout.fillWidth: true }
            SegmentedControl { options: [qsTr("Month"), qsTr("Week"), qsTr("Day")]; currentIndex: win.view; onActivated: index => win.view = index }
            IconButton { iconName: "nuke:save"; text: qsTr("Import and export"); onClicked: files.open() }
            IconButton { iconName: "list-add-symbolic"; text: qsTr("New event"); onClicked: editor.create(win.date, "") }
            Item { Layout.fillWidth: true }
        }
        Item { width: 1; height: win.noteTitle !== "" || store.problem !== "" ? Theme.spaceM : 0 }
        Banner {
            visible: win.noteTitle !== "" || store.problem !== ""
            x: Theme.spaceL
            width: parent.width - 2 * Theme.spaceL
            kind: win.noteTitle !== "" ? win.noteKind : "warning"
            title: win.noteTitle !== "" ? win.noteTitle : qsTr("Changes are not saved")
            text: win.noteTitle !== "" ? win.noteText : store.problem
            actionText: win.noteTitle !== "" ? qsTr("Close") : ""
            onAction: win.noteTitle = ""
        }
        Item { width: 1; height: win.noteTitle !== "" || store.problem !== "" ? Theme.spaceM : 0 }
    }

    Item {
        anchors { left: parent.left; right: agenda.visible ? agenda.left : parent.right; top: parent.top; bottom: parent.bottom }
        clip: true
        focus: true
        Keys.onLeftPressed: win.date = Dates.addDays(win.date, -1)
        Keys.onRightPressed: win.date = Dates.addDays(win.date, 1)
        Keys.onUpPressed: win.date = Dates.addDays(win.date, win.view === 0 ? -7 : 0)
        Keys.onDownPressed: win.date = Dates.addDays(win.date, win.view === 0 ? 7 : 0)
        Keys.onReturnPressed: editor.create(win.date, "")
        MonthView { anchors.fill: parent; current: win.view === 0; date: win.date; store: store; onSelected: date => win.date = date; onCreate: date => editor.create(date, ""); onEdit: uid => editor.change(uid) }
        TimeGrid { anchors.fill: parent; current: win.view === 1; date: win.date; store: store; onSelected: date => win.date = date; onCreate: (date, time) => editor.create(date, time); onEdit: uid => editor.change(uid) }
        TimeGrid { anchors.fill: parent; current: win.view === 2; count: 1; date: win.date; store: store; onSelected: date => win.date = date; onCreate: (date, time) => editor.create(date, time); onEdit: uid => editor.change(uid) }
    }
    Agenda {
        id: agenda
        anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
        width: 280
        visible: win.width >= 900 && win.view !== 1
        date: win.date
        store: store
        onCreate: date => editor.create(date, "")
        onEdit: uid => editor.change(uid)
    }
    DropArea {
        anchors.fill: parent
        onDropped: drop => { if (drop.hasUrls) store.importFile(decodeURIComponent(String(drop.urls[0]).replace(/^file:\/\//, ""))) }
    }
}
