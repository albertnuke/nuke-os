// Nuke.Ui. MIT.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Templates as T

// A few exclusive choices side by side. `names` are read by screen readers
// and shown as tool tips when the labels are short ("°C" -> "Celsius").
Rectangle {
    id: root
    property list<string> options
    property list<string> names
    property int currentIndex: 0
    signal activated(int index)

    implicitWidth: row.implicitWidth + 6
    implicitHeight: 36
    radius: Theme.radiusControl
    color: Theme.field
    border.color: Theme.border

    Row {
        id: row
        x: 3
        y: 3
        Repeater {
            model: root.options
            T.AbstractButton {
                id: segment
                required property int index
                required property string modelData
                readonly property bool current: index === root.currentIndex

                implicitWidth: Math.max(38, label.implicitWidth + 2 * Theme.spaceM)
                implicitHeight: root.implicitHeight - 6
                hoverEnabled: true
                text: modelData
                Accessible.role: Accessible.RadioButton
                Accessible.name: root.names[index] ?? modelData
                Accessible.checked: current
                onClicked: root.activated(index)
                Keys.onLeftPressed: root.activated(Math.max(0, index - 1))
                Keys.onRightPressed: root.activated(Math.min(root.options.length - 1, index + 1))

                contentItem: AppText {
                    id: label
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: segment.text
                    font.weight: Font.DemiBold
                    color: segment.current ? Theme.accentInk : segment.hovered ? Theme.text : Theme.textMuted
                }
                background: Rectangle {
                    radius: Theme.radiusControl - 3
                    color: segment.current ? Theme.accent : segment.hovered ? Theme.cardHover : Qt.alpha(Theme.cardHover, 0)
                    Behavior on color { ColorAnimation { duration: Theme.motionNormal } }
                    FocusRing { visible: segment.visualFocus }
                }
                Tip { text: root.names[segment.index] ?? ""; visible: segment.hovered && text !== "" }
            }
        }
    }
}
