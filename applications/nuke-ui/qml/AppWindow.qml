// Nuke.Ui. MIT.
import QtQuick
import QtQuick.Templates as T

// The window of a Nuke app. Set `header: HeaderBar { ... }`; the title bar
// itself is drawn by the compositor (labwc).
T.ApplicationWindow {
    width: 960
    height: 720
    minimumWidth: 420
    minimumHeight: 600
    visible: true
    color: Theme.window
    font: Theme.fontBody
}
