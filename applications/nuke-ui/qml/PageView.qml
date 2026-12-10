// Nuke.Ui. MIT.
import QtQuick

// A view that fades and rises into place when it becomes `current`. Stack
// several in one area; the ones that are not current cannot take the keyboard.
FocusScope {
    id: root
    property bool current: true
    property real rise: current ? 0 : Theme.spaceM

    enabled: current
    visible: opacity > 0
    opacity: current ? 1 : 0
    z: current ? 1 : 0
    transform: Translate { y: root.rise }
    Behavior on opacity { NumberAnimation { duration: root.current ? Theme.motionSlow : Theme.motionFast; easing.type: Easing.OutCubic } }
    Behavior on rise { NumberAnimation { duration: Theme.motionSlow; easing.type: Easing.OutCubic } }
}
