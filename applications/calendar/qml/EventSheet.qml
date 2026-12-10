// Nuke Calendar: adding and changing an event. MIT.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import Nuke.Ui

Sheet {
    id: sheet
    required property Store store
    property string uid
    property string startDate
    property string endDate
    property string until
    property string lastStart   // the start time before it was edited
    property string color
    property int repeat: 0
    property string wrong
    property bool sure: false
    readonly property var repeats: ["", "daily", "weekly", "monthly", "yearly"]

    function create(date: string, time: string): void {
        const now = Dates.addMinutes("00:00", Math.min(22, Math.floor(Dates.minute / 60) + 1) * 60)
        fill({ uid: "", title: "", location: "", notes: "", color: "", allDay: false, startDate: date, endDate: date,
               startTime: time || now, endTime: Dates.addMinutes(time || now, 60), repeat: "", until: "" })
    }
    function change(id: string): void {
        const e = store.event(id)
        if (e.uid)
            fill(e)
    }
    function fill(e: var): void {
        uid = e.uid
        name.text = e.title
        place.text = e.location
        notes.text = e.notes
        color = e.color
        allDay.checked = e.allDay
        startDate = e.startDate
        endDate = e.endDate
        startTime.text = Dates.time(e.startTime)
        endTime.text = Dates.time(e.endTime)
        if (e.allDay) {
            startTime.text = Dates.time("09:00")
            endTime.text = Dates.time("10:00")
        }
        lastStart = Dates.parseTime(startTime.text)
        repeat = Math.max(0, repeats.indexOf(e.repeat))
        until = e.until
        wrong = ""
        sure = false
        open()
        name.forceActiveFocus()
    }

    width: Math.min(540, (parent?.width ?? 540) - 2 * Theme.spaceL)
    title: uid === "" ? qsTr("New event") : qsTr("Event")
    actionText: uid === "" ? qsTr("Add") : qsTr("Save")
    closeOnAccept: false
    onAccepted: {
        wrong = store.put({ uid: uid, title: name.text, location: place.text, notes: notes.text, color: color, allDay: allDay.checked,
                            startDate: startDate, endDate: endDate, startTime: Dates.parseTime(startTime.text), endTime: Dates.parseTime(endTime.text),
                            repeat: repeats[repeat], until: until })
        if (wrong === "")
            close()
    }
    extraActions: PushButton {
        visible: sheet.uid !== ""
        variant: "destructive"
        text: !sheet.sure ? qsTr("Delete") : sheet.repeat > 0 ? qsTr("Delete every repeat") : qsTr("Really delete")
        onClicked: if (!sheet.sure) sheet.sure = true; else if (sheet.store.remove(sheet.uid)) sheet.close()
    }

    InputField { id: name; Layout.fillWidth: true; implicitHeight: 44; font.pixelSize: 17; placeholderText: qsTr("What is happening?"); onAccepted: sheet.accept() }
    GridLayout {
        Layout.fillWidth: true
        columns: 3
        columnSpacing: Theme.spaceM
        rowSpacing: Theme.spaceS
        AppText { Layout.preferredWidth: 60; muted: true; text: qsTr("Starts") }
        DateField {
            Layout.fillWidth: true
            date: sheet.startDate
            // The end moves along, so that the length stays.
            onPicked: date => { if (sheet.endDate === sheet.startDate || sheet.endDate < date) sheet.endDate = date; sheet.startDate = date }
        }
        InputField {
            id: startTime
            Layout.preferredWidth: 104
            enabled: !allDay.checked
            error: enabled && Dates.parseTime(text) === ""
            placeholderText: qsTr("Start")
            onEditingFinished: {
                const t = Dates.parseTime(text)
                if (t === "")
                    return
                text = Dates.time(t)
                // The end moves along here too.
                const end = Dates.parseTime(endTime.text)
                if (sheet.startDate === sheet.endDate && end !== "" && t !== sheet.lastStart)
                    endTime.text = Dates.time(Dates.addMinutes(t, Math.max(15, Dates.minutes(end) - Dates.minutes(sheet.lastStart))))
                sheet.lastStart = t
            }
        }
        AppText { muted: true; text: qsTr("Ends") }
        DateField { Layout.fillWidth: true; date: sheet.endDate; onPicked: date => sheet.endDate = date }
        InputField {
            id: endTime
            Layout.preferredWidth: 104
            enabled: !allDay.checked
            error: enabled && Dates.parseTime(text) === ""
            placeholderText: qsTr("End")
            onEditingFinished: { const t = Dates.parseTime(text); if (t !== "") text = Dates.time(t) }
        }
    }
    Toggle { id: allDay; Layout.fillWidth: true; text: qsTr("All day") }
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spaceM
        AppText { Layout.preferredWidth: 60; muted: true; text: qsTr("Repeat") }
        SegmentedControl {
            options: [qsTr("No"), qsTr("Day"), qsTr("Week"), qsTr("Month"), qsTr("Year")]
            names: [qsTr("Does not repeat"), qsTr("Every day"), qsTr("Every week"), qsTr("Every month"), qsTr("Every year")]
            currentIndex: sheet.repeat
            onActivated: index => sheet.repeat = index
        }
    }
    RowLayout {
        Layout.fillWidth: true
        visible: sheet.repeat > 0
        spacing: Theme.spaceM
        AppText { Layout.preferredWidth: 60; muted: true; text: qsTr("Until") }
        DateField { Layout.fillWidth: true; date: sheet.until; emptyText: qsTr("For ever"); onPicked: date => sheet.until = date }
        PushButton { visible: sheet.until !== ""; text: qsTr("For ever"); onClicked: sheet.until = "" }
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spaceM
        AppText { Layout.preferredWidth: 60; muted: true; text: qsTr("Colour") }
        Repeater {
            model: Theme.accents
            T.AbstractButton {
                id: swatch
                required property var modelData
                readonly property bool here: (sheet.color === "" ? Theme.accentName : sheet.color) === modelData.name
                implicitWidth: 30
                implicitHeight: 30
                hoverEnabled: true
                Accessible.role: Accessible.RadioButton
                Accessible.name: modelData.label
                Accessible.checked: here
                onClicked: sheet.color = modelData.name
                background: Rectangle {
                    radius: 15
                    color: "transparent"
                    border.width: swatch.here ? 2 : 0
                    border.color: swatch.modelData.accent
                    Rectangle { anchors.centerIn: parent; width: swatch.here ? 20 : swatch.hovered ? 26 : 22; height: width; radius: width / 2; color: swatch.modelData.accent; Behavior on width { NumberAnimation { duration: Theme.motionFast } } }
                    FocusRing { visible: swatch.visualFocus; targetRadius: 15 }
                }
            }
        }
    }
    InputField { id: place; Layout.fillWidth: true; placeholderText: qsTr("Place") }
    EditArea { id: notes; Layout.fillWidth: true; Layout.preferredHeight: 76; placeholderText: qsTr("Notes") }
    AppText { Layout.fillWidth: true; visible: text !== ""; wrapMode: Text.Wrap; color: Theme.dangerText; text: sheet.wrong }
}
