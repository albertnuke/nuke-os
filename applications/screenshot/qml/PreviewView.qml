// Nuke Screenshot: the new picture, to save, copy or discard. MIT.
import QtQuick
import QtQuick.Layouts
import Nuke.Ui

Item {
    id: root
    required property Capture capture
    signal copied()

    function copy(): void {
        capture.copy()
        copied()
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theme.spaceXl
        spacing: Theme.spaceL

        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Theme.radiusCard
            color: Theme.field
            border.color: Theme.border
            Image {
                id: picture
                anchors.centerIn: parent
                // Never larger than it is.
                readonly property real fit: Math.min(1, (parent.width - 2 * Theme.spaceL) / Math.max(1, root.capture.size.width),
                                                     (parent.height - 2 * Theme.spaceL) / Math.max(1, root.capture.size.height))
                width: root.capture.size.width * fit
                height: root.capture.size.height * fit
                source: root.capture.source
                cache: false
                mipmap: true
                Accessible.role: Accessible.Graphic
                Accessible.name: qsTr("The new screenshot")
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: -1
                    color: "transparent"
                    border.color: Theme.border
                }
            }
        }

        Banner {
            Layout.fillWidth: true
            visible: root.capture.savedPath !== "" || root.capture.error !== ""
            kind: root.capture.error !== "" ? "error" : "success"
            title: root.capture.error !== "" ? qsTr("Not saved") : qsTr("Saved")
            text: root.capture.error !== "" ? root.capture.error : root.capture.savedPath
            actionText: root.capture.error !== "" ? "" : qsTr("Show in folder")
            onAction: root.capture.showFolder()
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spaceS
            PushButton {
                variant: root.capture.savedPath === "" ? "destructive" : "secondary"
                iconName: root.capture.savedPath === "" ? "user-trash-symbolic" : "nuke:region"
                text: root.capture.savedPath === "" ? qsTr("Discard") : qsTr("New screenshot")
                onClicked: root.capture.discard()
            }
            Item { Layout.fillWidth: true }
            PushButton {
                iconName: "nuke:copy"
                text: qsTr("Copy and close")
                onClicked: root.copy()
            }
            PushButton {
                variant: "primary"
                iconName: "nuke:save"
                text: qsTr("Save")
                enabled: root.capture.savedPath === ""
                onClicked: root.capture.save()
            }
        }
    }
}
