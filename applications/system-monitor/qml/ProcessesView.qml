// Nuke System Monitor: the processes, and ending one. MIT.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import Nuke.Ui

PageView {
    id: root
    readonly property int margin: width < 600 ? Theme.spaceL : Theme.spaceXl
    readonly property bool wide: width >= 640
    property string problem
    property string done

    function find(): void { search.forceActiveFocus(); search.selectAll() }
    function askToEnd(): void {
        if (processes.selected === 0 || !processes.selectedMine)
            return
        root.problem = ""
        root.done = ""
        endSheet.name = processes.selectedName
        endSheet.pid = processes.selected
        endSheet.open()
    }

    Processes {
        id: processes
        active: root.current
        onEnded: name => { forceSheet.close(); root.done = qsTr("%1 has ended.").arg(name) }
        onStillRunning: name => { forceSheet.name = name; forceSheet.open() }
        onFailed: (name, reason) => root.problem = qsTr("%1 was not ended. %2").arg(name).arg(reason)
        onSelectedChanged: if (selected !== endSheet.pid) endSheet.close()
    }
    Timer { running: root.done !== ""; interval: 5000; onTriggered: root.done = "" }

    Sheet {
        id: endSheet
        property string name
        property int pid
        iconName: "dialog-warning-symbolic"
        destructive: true
        title: qsTr("End %1?").arg(name)
        text: qsTr("Process %1 is asked to quit. Work that is not saved in it may be lost.").arg(pid)
        actionText: qsTr("End process")
        onAccepted: processes.end(false)
    }
    Sheet {
        id: forceSheet
        property string name
        iconName: "dialog-warning-symbolic"
        destructive: true
        title: qsTr("%1 is still running").arg(name)
        text: qsTr("It did not quit when asked. Stopping it by force cannot be refused, and it gets no chance to save anything.")
        cancelText: qsTr("Keep waiting")
        actionText: qsTr("Force stop")
        onAccepted: processes.end(true)
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: root.margin
        spacing: Theme.spaceM

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spaceM
            SearchField {
                id: search
                Layout.fillWidth: true
                placeholderText: qsTr("Search by name, command or number")
                onTextChanged: processes.search = text.trim()
                Keys.onDownPressed: list.forceActiveFocus()
            }
            Toggle { text: root.wide ? qsTr("Only mine") : qsTr("Mine"); checked: processes.onlyMine; onToggled: processes.onlyMine = checked }
        }
        Banner {
            Layout.fillWidth: true
            visible: root.problem !== "" || root.done !== ""
            kind: root.problem !== "" ? "error" : "success"
            text: root.problem || root.done
        }

        Card {
            Layout.fillWidth: true
            Layout.fillHeight: true
            padding: 1
            ColumnLayout {
                anchors.fill: parent
                spacing: 0
                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: Theme.spaceL
                    Layout.rightMargin: Theme.spaceL
                    Layout.preferredHeight: 40
                    spacing: Theme.spaceM
                    ColumnTitle { key: "name"; text: qsTr("Name"); Layout.fillWidth: true }
                    ColumnTitle { key: "user"; text: qsTr("User"); visible: root.wide; Layout.preferredWidth: 90 }
                    ColumnTitle { key: "pid"; text: qsTr("Number"); visible: root.wide; numeric: true; Layout.preferredWidth: 80 }
                    ColumnTitle { key: "cpu"; text: qsTr("Processor"); numeric: true; Layout.preferredWidth: 92 }
                    ColumnTitle { key: "memory"; text: qsTr("Memory"); numeric: true; Layout.preferredWidth: 88 }
                }
                Divider { Layout.fillWidth: true }
                ListView {
                    id: list
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    activeFocusOnTab: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: processes
                    T.ScrollBar.vertical: ThinScrollBar {}
                    Accessible.role: Accessible.List
                    Accessible.name: qsTr("Processes")

                    function step(by: int): void {
                        const row = Math.max(0, Math.min(count - 1, processes.rowOf(processes.selected) + by))
                        processes.selected = model.data(model.index(row, 0), Qt.UserRole)
                        positionViewAtIndex(row, ListView.Contain)
                    }
                    Keys.onUpPressed: if (count > 0) step(-1)
                    Keys.onDownPressed: if (count > 0) step(1)
                    Keys.onDeletePressed: root.askToEnd()

                    delegate: Rectangle {
                        id: row
                        required property int pid
                        required property string name
                        required property string command
                        required property string user
                        required property real cpu
                        required property real memory
                        required property bool mine
                        required property string icon
                        readonly property bool chosen: pid === processes.selected
                        width: list.width
                        height: 46
                        color: chosen ? Qt.alpha(Theme.accent, Theme.dark ? 0.32 : 0.14) : hover.hovered ? Theme.cardHover : Qt.alpha(Theme.cardHover, 0)
                        Accessible.role: Accessible.ListItem
                        Accessible.name: name + " " + pid
                        Accessible.selected: chosen
                        HoverHandler { id: hover }
                        TapHandler { onTapped: { list.forceActiveFocus(); processes.selected = row.pid } }
                        Rectangle { visible: row.chosen; width: 3; height: parent.height; color: Theme.accent }
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Theme.spaceL
                            anchors.rightMargin: Theme.spaceL
                            spacing: Theme.spaceM
                            AppIcon { name: row.icon; size: 24 }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0
                                AppText { Layout.fillWidth: true; font.weight: Font.Medium; text: row.name }
                                AppText { Layout.fillWidth: true; visible: text !== ""; role: "caption"; muted: true; textFormat: Text.PlainText; maximumLineCount: 1; text: row.command }
                            }
                            AppText { Layout.preferredWidth: 90; visible: root.wide; muted: true; text: row.user }
                            AppText { Layout.preferredWidth: 80; visible: root.wide; muted: true; horizontalAlignment: Text.AlignRight; font.features: { "tnum": 1 } text: row.pid }
                            AppText {
                                Layout.preferredWidth: 92
                                horizontalAlignment: Text.AlignRight
                                font.features: { "tnum": 1 }
                                muted: row.cpu < 0.0005
                                font.weight: row.cpu >= 0.1 ? Font.DemiBold : Font.Normal
                                text: qsTr("%1%").arg((row.cpu * 100).toLocaleString(Qt.locale(), "f", 1))
                            }
                            AppText { Layout.preferredWidth: 88; horizontalAlignment: Text.AlignRight; muted: row.memory === 0; font.features: { "tnum": 1 } text: row.memory > 0 ? Format.size(row.memory) : "–" }
                        }
                    }
                    EmptyState {
                        anchors.centerIn: parent
                        width: parent.width
                        visible: list.count === 0
                        iconName: "edit-find-symbolic"
                        title: qsTr("No process found")
                        text: qsTr("Nothing matches this search.")
                    }
                    FocusRing { visible: list.activeFocus && processes.selected === 0; anchors.margins: 1 }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spaceM
            AppText {
                Layout.fillWidth: true
                muted: true
                text: processes.selected === 0 ? qsTr("%1 of %2 processes").arg(list.count).arg(processes.total)
                    : processes.selectedMine ? qsTr("%1 (%2)").arg(processes.selectedName).arg(processes.selected)
                    : qsTr("%1 belongs to another user or to the system").arg(processes.selectedName)
            }
            PushButton {
                variant: "destructive"
                enabled: processes.selected !== 0 && processes.selectedMine
                text: qsTr("End process")
                onClicked: root.askToEnd()
            }
        }
    }

    component ColumnTitle: T.AbstractButton {
        id: head
        required property string key
        property bool numeric: false
        readonly property bool current: processes.sortKey === key
        implicitHeight: 40
        hoverEnabled: true
        onClicked: if (current) processes.descending = !processes.descending; else processes.sortKey = key
        Accessible.name: qsTr("Sort by %1").arg(text)
        contentItem: AppText {
            role: "caption"
            font.weight: Font.DemiBold
            muted: !head.current && !head.hovered
            horizontalAlignment: head.numeric ? Text.AlignRight : Text.AlignLeft
            verticalAlignment: Text.AlignVCenter
            text: head.text + (head.current ? (processes.descending ? " ↓" : " ↑") : "")
        }
        background: Item { FocusRing { visible: head.visualFocus } }
    }
}
