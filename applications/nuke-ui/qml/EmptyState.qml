// Nuke.Ui. MIT.
import QtQuick
import QtQuick.Layouts

// The middle of a view with nothing to show: first run, no results, or (with
// error: true) something that failed. Extra items go below the text.
ColumnLayout {
    id: root
    property string iconName
    property url iconFallback
    property bool error: false
    property string title
    property string text
    property string actionText
    signal action()
    readonly property bool glyph: iconName.endsWith("-symbolic") || iconName.startsWith("nuke:")

    spacing: Theme.spaceS
    Rectangle {
        Layout.alignment: Qt.AlignHCenter
        Layout.bottomMargin: Theme.spaceS
        implicitWidth: root.glyph ? 72 : 112
        implicitHeight: implicitWidth
        radius: width / 2
        color: !root.glyph ? "transparent" : Qt.alpha(root.error ? Theme.danger : Theme.accent, 0.14)
        AppIcon {
            anchors.centerIn: parent
            name: root.iconName
            fallback: root.iconFallback
            size: root.glyph ? 32 : 112
            color: root.error ? Theme.dangerText : Theme.link
        }
    }
    AppText {
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignHCenter
        role: "title"
        text: root.title
        wrapMode: Text.Wrap
    }
    AppText {
        Layout.fillWidth: true
        Layout.maximumWidth: 440
        Layout.alignment: Qt.AlignHCenter
        horizontalAlignment: Text.AlignHCenter
        visible: text !== ""
        muted: true
        lineHeight: 1.25
        text: root.text
        wrapMode: Text.Wrap
    }
    PushButton {
        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: Theme.spaceM
        visible: root.actionText !== ""
        variant: "primary"
        text: root.actionText
        onClicked: root.action()
    }
}
