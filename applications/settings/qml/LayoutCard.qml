// Nuke Settings: back to the desktop layout of a new account. MIT.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Nuke.Ui

Card {
    id: root

    function ask(): void {
        if (layout.isDefault())
            already.open()
        else
            confirm.open()
    }
    function reset(): void {
        if (layout.reset())
            done.open()
        else
            failed.open()
    }

    LayoutReset { id: layout }

    RowLayout {
        anchors.fill: parent
        spacing: Theme.spaceL
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            AppText { Layout.fillWidth: true; font.weight: Font.DemiBold; text: qsTr("Desktop layout") }
            AppText { Layout.fillWidth: true; role: "caption"; muted: true; wrapMode: Text.Wrap; text: qsTr("Go back to the dock, Files view and keyboard shortcuts that a new account gets. Your own are backed up first.") }
        }
        PushButton { text: qsTr("Reset desktop layout"); onClicked: root.ask() }
    }

    Sheet {
        id: already
        iconName: "dialog-information-symbolic"
        title: qsTr("Nothing to reset")
        text: qsTr("Your desktop has the layout of a new account already.")
        cancelText: qsTr("Close")
    }

    Sheet {
        id: confirm
        iconName: "dialog-warning-symbolic"
        destructive: true
        title: qsTr("Reset desktop layout?")
        text: qsTr("These files are replaced with those of a new account. Changes you made in them, such as your own dock, wallpaper or shortcuts, no longer apply.")
        actionText: qsTr("Reset layout")
        onAccepted: root.reset()

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: list.implicitHeight + 2 * Theme.spaceM
            radius: Theme.radiusControl
            color: Theme.field
            border.color: Theme.border
            ColumnLayout {
                id: list
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spaceM }
                spacing: Theme.spaceS
                Repeater {
                    model: layout.files
                    ColumnLayout {
                        id: file
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: 0
                        AppText { Layout.fillWidth: true; wrapMode: Text.Wrap; text: file.modelData.what }
                        PathText { text: file.modelData.path }
                    }
                }
            }
        }
        AppText {
            Layout.fillWidth: true
            muted: true
            wrapMode: Text.Wrap
            lineHeight: 1.25
            textFormat: Text.PlainText
            text: qsTr("Your files are first copied to a folder with the date and time in %1. The new layout is complete when you have logged out and in again.").arg(layout.backupRoot)
        }
    }

    Sheet {
        id: done
        iconName: "object-select-symbolic"
        title: qsTr("Desktop layout reset")
        text: qsTr("Log out and in again to see all of it.")
              + (layout.backup === "" ? " " + qsTr("There were no files of yours to back up.") : "")
        cancelText: qsTr("Close")
        extraActions: PushButton {
            visible: layout.backup !== ""
            text: qsTr("Open folder")
            iconName: "folder-open-symbolic"
            onClicked: Qt.openUrlExternally(layout.backupUrl)
        }
        Rectangle {
            Layout.fillWidth: true
            visible: layout.backup !== ""
            implicitHeight: kept.implicitHeight + 2 * Theme.spaceM
            radius: Theme.radiusControl
            color: Theme.field
            border.color: Theme.border
            ColumnLayout {
                id: kept
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spaceM }
                spacing: 2
                AppText { Layout.fillWidth: true; text: qsTr("Your old files are in") }
                PathText { text: layout.shown(layout.backup) }
            }
        }
    }

    Sheet {
        id: failed
        iconName: "dialog-error-symbolic"
        iconColor: Theme.dangerText
        title: qsTr("The layout was not reset")
        text: layout.error + (layout.backup === "" ? " " + qsTr("Your files are as they were.") : "")
        actionText: qsTr("Try again")
        cancelText: qsTr("Close")
        onAccepted: root.reset()
    }

    component PathText: AppText {
        Layout.fillWidth: true
        role: "caption"
        muted: true
        font.family: Theme.monoFamily
        wrapMode: Text.WrapAnywhere
        textFormat: Text.PlainText
    }
}
