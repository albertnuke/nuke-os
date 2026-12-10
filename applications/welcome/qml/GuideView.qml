// Nuke Welcome: GETTING-STARTED.md, laid out with the kit. MIT.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Nuke.Ui

ScrollPage {
    id: root
    required property Welcome welcome
    maximumWidth: 760

    Repeater {
        model: root.welcome.guide
        ColumnLayout {
            id: section
            required property var modelData
            Layout.fillWidth: true
            spacing: Theme.spaceM
            SectionHeader { Layout.fillWidth: true; visible: text !== ""; text: section.modelData.title }
            Card {
                Layout.fillWidth: true
                padding: Theme.spaceL
                ColumnLayout {
                    anchors.fill: parent
                    spacing: 0
                    Repeater {
                        model: section.modelData.rows
                        ColumnLayout {
                            id: shortcut
                            required property var modelData
                            required property int index
                            Layout.fillWidth: true
                            spacing: 0
                            Divider { Layout.fillWidth: true; visible: shortcut.index > 0 }
                            RowLayout {
                                Layout.fillWidth: true
                                Layout.topMargin: Theme.spaceS
                                Layout.bottomMargin: Theme.spaceS
                                spacing: Theme.spaceL
                                KeyCaps { Layout.fillWidth: true; Layout.preferredWidth: 3; text: shortcut.modelData.keys }
                                AppText { Layout.fillWidth: true; Layout.preferredWidth: 2; muted: true; wrapMode: Text.Wrap; text: shortcut.modelData.action }
                            }
                        }
                    }
                    AppText {
                        Layout.fillWidth: true
                        Layout.topMargin: section.modelData.rows.length > 0 ? Theme.spaceM : 0
                        visible: text !== ""
                        wrapMode: Text.Wrap
                        lineHeight: 1.3
                        textFormat: Text.MarkdownText
                        text: section.modelData.text
                        onLinkActivated: link => Qt.openUrlExternally(link)
                    }
                }
            }
        }
    }
    PushButton {
        Layout.alignment: Qt.AlignRight
        text: qsTr("All documents")
        onClicked: root.welcome.openDocuments()
    }
}
