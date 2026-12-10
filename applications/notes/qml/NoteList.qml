// Nuke Notes: the list. MIT.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import Nuke.Ui

FocusScope {
    id: root
    required property NoteStore store
    property string current
    signal chosen(string name)
    signal edit()
    function find(): void { field.forceActiveFocus(); field.selectAll() }
    function clear(): void { field.text = "" }

    ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: Theme.spaceM
        spacing: Theme.spaceM
        SearchField {
            id: field
            Layout.fillWidth: true
            Layout.leftMargin: Theme.spaceM
            Layout.rightMargin: Theme.spaceM
            placeholderText: qsTr("Search notes")
            onTextChanged: root.store.search = text
            Keys.onDownPressed: { list.forceActiveFocus(); if (list.count > 0) root.chosen(root.store.nameAt(Math.max(0, list.currentIndex))) }
        }
        Connections { target: root.store; function onSearchChanged() { if (field.text !== root.store.search) field.text = root.store.search } }
        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            leftMargin: Theme.spaceM
            rightMargin: Theme.spaceM
            bottomMargin: Theme.spaceM
            spacing: Theme.spaceXs
            clip: true
            focus: true
            activeFocusOnTab: true
            boundsBehavior: Flickable.StopAtBounds
            model: root.store
            currentIndex: -1
            highlightMoveDuration: Theme.motionNormal
            Accessible.role: Accessible.List
            Accessible.name: qsTr("Notes")
            T.ScrollBar.vertical: ThinScrollBar {}
            Keys.onUpPressed: root.step(-1)
            Keys.onDownPressed: root.step(1)
            Keys.onReturnPressed: root.edit()
            move: Transition { NumberAnimation { property: "y"; duration: Theme.motionSlow; easing.type: Easing.OutCubic } }
            displaced: Transition { NumberAnimation { property: "y"; duration: Theme.motionSlow; easing.type: Easing.OutCubic } }
            add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.motionNormal } }

            delegate: T.AbstractButton {
                id: row
                required property string name
                required property string title
                required property string preview
                required property string when
                readonly property bool current: name === root.current
                width: list.width - 2 * Theme.spaceM
                implicitHeight: column.implicitHeight + 2 * Theme.spaceM
                hoverEnabled: true
                focusPolicy: Qt.NoFocus
                opacity: 1
                Accessible.name: title + ", " + when
                onClicked: root.chosen(name)
                onDoubleClicked: root.edit()
                background: Rectangle {
                    radius: Theme.radiusCard
                    color: row.current ? Qt.alpha(Theme.accent, Theme.dark ? 0.24 : 0.12) : row.hovered ? Theme.cardHover : Qt.alpha(Theme.cardHover, 0)
                    border.width: row.current ? 1 : 0
                    border.color: Qt.alpha(Theme.accent, list.activeFocus ? 1 : 0.5)
                    Behavior on color { ColorAnimation { duration: Theme.motionFast } }
                }
                contentItem: Item {
                    Column {
                        id: column
                        anchors { left: parent.left; right: parent.right; margins: Theme.spaceM; verticalCenter: parent.verticalCenter }
                        spacing: 3
                        AppText { width: parent.width; font.weight: Font.DemiBold; text: row.title }
                        AppText { width: parent.width; visible: text !== ""; muted: true; text: row.preview }
                        AppText { width: parent.width; role: "caption"; muted: true; text: row.when }
                    }
                }
            }
            AppText {
                anchors.centerIn: parent
                width: parent.width - 2 * Theme.spaceXl
                visible: list.count === 0 && root.store.search !== ""
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                muted: true
                text: qsTr("No note has “%1”.").arg(root.store.search)
            }
        }
    }
    function step(by: int): void {
        const row = Math.max(0, Math.min(list.count - 1, store.rowOf(current) + by))
        if (list.count > 0)
            chosen(store.nameAt(row))
        list.positionViewAtIndex(row, ListView.Contain)
    }
}
