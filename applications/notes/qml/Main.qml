// Nuke Notes. MIT.
import QtQuick
import QtQuick.Layouts
import Nuke.Ui

AppWindow {
    id: win
    property bool startNew: false
    property string current
    property bool writing: false               // narrow: the note, not the list
    property bool removed: false
    readonly property bool narrow: width < 640
    readonly property bool empty: store.total === 0

    width: 920
    height: 620
    minimumWidth: 360
    minimumHeight: 380
    title: current === "" ? qsTr("Notes") : store.title(current) + " – " + qsTr("Notes")

    function choose(name: string): void {
        if (name === current)
            return
        const before = current
        current = name
        if (before !== "")
            store.leave(before)
    }
    function create(): void {
        removed = false
        if (current === "" || store.text(current).trim() !== "")
            choose(store.create())
        writing = true
        editor.start()
    }
    function remove(): void {
        const row = store.rowOf(current), name = current
        if (name === "")
            return
        const written = store.text(name).trim() !== ""
        if (!store.remove(name))
            return
        current = store.nameAt(Math.max(0, Math.min(row, store.count - 1)))
        writing = false
        removed = written
        if (written)
            hide.restart()
    }

    NoteStore {
        id: store
        onRenamed: (from, to) => { if (win.current === from) win.current = to }
        onChanged: if (win.current !== "" && !has(win.current)) win.current = nameAt(0)
    }
    Timer { id: hide; interval: 12000; onTriggered: win.removed = false }
    Component.onCompleted: {
        current = store.nameAt(0)
        if (startNew)
            create()
    }
    onClosing: if (current !== "") store.leave(current)
    onActiveChanged: if (active) store.refresh()

    Shortcut { sequences: [StandardKey.New]; onActivated: win.create() }
    Shortcut { sequences: [StandardKey.Find]; onActivated: { win.writing = false; list.find() } }
    Shortcut { sequence: "Ctrl+D"; onActivated: win.remove() }
    Shortcut { sequences: [StandardKey.Quit]; onActivated: win.close() }

    header: HeaderBar {
        title: qsTr("Notes")
        iconName: "nuke-notes"
        backVisible: win.narrow && win.writing && !win.empty
        onBack: win.writing = false
        IconButton { visible: win.current !== "" && (!win.narrow || win.writing); iconName: "nuke:trash"; text: qsTr("Delete this note"); onClicked: win.remove() }
        PushButton { iconName: "nuke:add"; variant: "primary"; text: qsTr("New note"); onClicked: win.create() }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0
        Banner {
            Layout.fillWidth: true
            Layout.margins: Theme.spaceM
            visible: store.error !== ""
            kind: "error"
            title: qsTr("Not saved")
            text: store.error
            actionText: qsTr("Try again")
            onAction: store.save()
        }
        Banner {
            Layout.fillWidth: true
            Layout.margins: Theme.spaceM
            visible: win.removed && store.canRestore
            kind: "info"
            title: qsTr("The note is in the Trash")
            actionText: qsTr("Undo")
            onAction: {
                const name = store.restore()
                win.removed = false
                if (name !== "")
                    win.choose(name)
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: !win.empty
            spacing: 0
            NoteList {
                id: list
                Layout.preferredWidth: win.narrow ? -1 : 290
                Layout.fillWidth: win.narrow
                Layout.fillHeight: true
                visible: !win.narrow || !win.writing
                store: store
                current: win.current
                onChosen: name => { win.choose(name); if (win.narrow && !activeFocus) win.writing = true }
                onEdit: { win.writing = true; editor.start() }
            }
            Rectangle { Layout.fillHeight: true; implicitWidth: 1; visible: !win.narrow; color: Theme.border }
            Editor {
                id: editor
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: win.current !== "" && (!win.narrow || win.writing)
                store: store
                name: win.current
            }
        }
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: win.empty
            Column {
                anchors.centerIn: parent
                width: Math.min(parent.width - 2 * Theme.spaceXl, 420)
                spacing: Theme.spaceM
                Image { anchors.horizontalCenter: parent.horizontalCenter; source: "qrc:/qt/qml/Nuke/Ui/art/mark.svg"; sourceSize: Qt.size(96, 96); Accessible.ignored: true }
                AppText { width: parent.width; horizontalAlignment: Text.AlignHCenter; role: "title"; text: qsTr("A place for your thoughts") }
                AppText { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; muted: true; text: qsTr("Notes are saved as you type, as plain text files that stay on this computer.") }
                PushButton { anchors.horizontalCenter: parent.horizontalCenter; variant: "primary"; iconName: "nuke:add"; text: qsTr("Write the first one"); onClicked: win.create() }
            }
        }
    }
}
