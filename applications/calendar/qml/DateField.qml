// Nuke Calendar: a date that opens a small month when pressed. MIT.
import QtQuick
import QtQuick.Templates as T
import Nuke.Ui

T.AbstractButton {
    id: control
    property string date
    property string emptyText
    signal picked(string date)
    implicitWidth: 170
    implicitHeight: 38
    hoverEnabled: true
    text: date === "" ? emptyText : Dates.format(date, "ddd d MMM yyyy")
    Accessible.name: text
    onClicked: { month.date = date === "" ? Dates.today : date; month.shown = month.date; popup.open() }
    contentItem: AppText { leftPadding: Theme.spaceM; verticalAlignment: Text.AlignVCenter; color: control.date === "" ? Theme.textMuted : Theme.text; text: control.text }
    background: Rectangle {
        radius: Theme.radiusControl
        color: Theme.field
        border.width: popup.visible || control.visualFocus ? 2 : 1
        border.color: popup.visible || control.visualFocus ? Theme.accent : control.hovered ? Theme.textMuted : Theme.border
    }
    T.Popup {
        id: popup
        y: control.height + 4
        width: 276
        implicitHeight: contentItem.implicitHeight + 2 * padding
        height: implicitHeight
        margins: Theme.spaceS
        padding: Theme.spaceM
        focus: true
        background: Rectangle { radius: Theme.radiusCard; color: Theme.card; border.color: Theme.border; Shadow { z: -1; radius: Theme.radiusCard } }
        contentItem: MiniMonth { id: month; onPicked: date => { popup.close(); control.picked(date) } }
    }
}
