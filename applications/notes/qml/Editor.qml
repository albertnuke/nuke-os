// Nuke Notes: one note. MIT.
import QtQuick
import QtQuick.Layouts
import Nuke.Ui

Item {
    id: root
    required property NoteStore store
    property string name
    readonly property int margin: Math.max(Theme.spaceXl, (width - 720) / 2)
    property bool loading: false
    function load(): void {
        loading = true
        edit.text = store.text(name)
        edit.area.cursorPosition = edit.area.length
        edit.flickable.contentY = 0
        loading = false
    }
    function start(): void { edit.area.forceActiveFocus() }
    onNameChanged: load()
    Connections {
        target: root.store
        function onReplaced(name: string): void { if (name === root.name && edit.text !== root.store.text(name)) root.load() }
    }
    NoteHighlighter { target: edit.area.textDocument; search: root.store.search; mark: Qt.alpha(Theme.warning, 0.35); titleSize: 26 }

    EditArea {
        id: edit
        anchors { fill: parent; topMargin: Theme.spaceXl; leftMargin: root.margin; bottomMargin: 34 }
        framed: false
        placeholderText: qsTr("Write something…")
        area.rightPadding: root.margin
        area.font.pixelSize: 16
        area.onTextChanged: if (!root.loading && root.name !== "") root.store.setText(root.name, text)
    }
    Rectangle {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: 34
        color: Theme.window
        AppText {
            readonly property int words: edit.text.split(/\s+/).filter(w => w !== "").length
            anchors { left: parent.left; leftMargin: root.margin; verticalCenter: parent.verticalCenter }
            role: "caption"
            muted: true
            text: { root.store.total; edit.text; return root.store.changedText(root.name) + "  ·  " + (words === 1 ? qsTr("1 word") : qsTr("%1 words").arg(words)) }
        }
    }
}
