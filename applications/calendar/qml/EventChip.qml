// Nuke Calendar: one event in a month's day. MIT.
import QtQuick
import QtQuick.Templates as T
import Nuke.Ui

T.AbstractButton {
    id: chip
    required property var entry
    readonly property color tone: (Theme.accents.find(a => a.name === entry.color) ?? Theme.currentAccent).accent
    implicitHeight: 20
    hoverEnabled: true
    text: entry.title
    Accessible.name: entry.allDay ? text : Dates.time(entry.start) + " " + text
    contentItem: Row {
        leftPadding: chip.entry.allDay ? 7 : 4
        spacing: 5
        Rectangle { visible: !chip.entry.allDay; anchors.verticalCenter: parent.verticalCenter; width: 7; height: 7; radius: 3.5; color: chip.tone }
        AppText {
            anchors.verticalCenter: parent.verticalCenter
            width: chip.width - (chip.entry.allDay ? 12 : 20)
            role: "caption"
            textFormat: Text.PlainText
            font.weight: Font.Medium
            color: chip.entry.allDay ? Theme.accentInk : Theme.text
            text: chip.entry.allDay || !chip.entry.starts || chip.width < 110 ? chip.text : Dates.time(chip.entry.start) + "  " + chip.text
        }
    }
    background: Rectangle {
        radius: 5
        color: chip.entry.allDay ? (chip.hovered ? Qt.lighter(chip.tone, 1.08) : chip.tone) : chip.hovered ? Qt.alpha(chip.tone, 0.28) : Qt.alpha(chip.tone, Theme.dark ? 0.16 : 0.10)
        FocusRing { visible: chip.visualFocus }
    }
}
