// Nuke Screenshot. MIT.
pragma ComponentBehavior: Bound
import QtQuick
import QtQml
import Nuke.Ui

AppWindow {
    id: win
    // Set from the command line (main.cpp).
    property string startMode
    property int startDelay: 0
    property bool saveAndQuit: false

    width: 720
    height: 600
    minimumHeight: 480
    title: capture.hasImage ? qsTr("New screenshot") : qsTr("Screenshot")
    onClosing: Qt.quit()

    function take(mode: string, windowId: string, seconds: int): void {
        // A single window is captured without what is in front of it.
        if (mode !== "window")
            hide()
        if (mode === "screen")
            capture.takeScreen(seconds)
        else if (mode === "window")
            capture.takeWindow(windowId, seconds)
        else
            capture.takeStills(seconds)
    }
    function present(): void {
        show()
        raise()
        requestActivate()
    }

    Component.onCompleted: {
        if (startMode === "window")
            chooser.chooseWindow()
        else if (startMode !== "")
            take(startMode, "", startDelay)
    }

    Capture {
        id: capture
        onTaken: {
            if (!win.saveAndQuit) {
                win.present()
            } else if (save()) {
                console.info(savedPath)
                Qt.quit()
            } else {
                console.warn(error)
                Qt.exit(1)
            }
        }
        onFailed: {
            if (!win.saveAndQuit)
                return win.present()
            console.warn(error)
            Qt.exit(1)
        }
    }

    // The still picture of every screen, to draw a rectangle on.
    Instantiator {
        model: capture.stills
        delegate: RegionWindow {
            onSelected: (index, part) => capture.crop(index, part)
            onCancelled: {
                capture.cancel()
                if (win.startMode !== "" && !capture.hasImage)
                    Qt.quit()
                else
                    win.present()
            }
        }
    }

    Shortcut { sequences: [StandardKey.Quit]; onActivated: Qt.quit() }
    Shortcut { sequences: [StandardKey.Save]; enabled: capture.hasImage; onActivated: capture.save() }
    Shortcut { sequences: [StandardKey.Copy]; enabled: capture.hasImage; onActivated: preview.copy() }
    Shortcut { sequences: [StandardKey.New]; enabled: capture.hasImage; onActivated: capture.discard() }
    Shortcut { sequences: [StandardKey.Cancel]; onActivated: capture.hasImage ? capture.discard() : Qt.quit() }

    header: HeaderBar {
        title: capture.hasImage ? qsTr("New screenshot") : qsTr("Screenshot")
        subtitle: capture.hasImage ? qsTr("%1 × %2 pixels").arg(capture.size.width).arg(capture.size.height) : ""
        iconName: capture.hasImage ? "" : "nuke-screenshot"
        backVisible: capture.hasImage
        onBack: capture.discard()
    }

    ChooserView {
        id: chooser
        anchors.fill: parent
        visible: !capture.hasImage
        enabled: visible
        capture: capture
        onTake: (mode, windowId, seconds) => win.take(mode, windowId, seconds)
    }
    PreviewView {
        id: preview
        anchors.fill: parent
        visible: capture.hasImage
        enabled: visible
        capture: capture
        onCopied: {
            win.hide()
            capture.quitWhenPasted()
        }
    }
}
