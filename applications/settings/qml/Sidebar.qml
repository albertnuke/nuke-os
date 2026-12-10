// Nuke Settings: the list of pages, with a search. MIT.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import Nuke.Ui

Item {
    id: root
    property var pages: []
    property string current
    signal chosen(string page)
    readonly property var found: {
        const words = search.text.toLowerCase().split(/\s+/).filter(w => w !== "")
        return pages.filter(p => words.every(w => (p.title + " " + p.keywords).toLowerCase().includes(w)))
    }
    function find(): void { search.forceActiveFocus(); search.selectAll() }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theme.spaceL
        spacing: Theme.spaceL
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Theme.spaceXs
            spacing: Theme.spaceM
            Image { source: "qrc:/qt/qml/Nuke/Ui/art/mark.svg"; sourceSize: Qt.size(40, 40); Accessible.ignored: true }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                AppText { Layout.fillWidth: true; role: "heading"; font.pixelSize: 18; text: qsTr("Settings") }
                AppText { Layout.fillWidth: true; role: "caption"; muted: true; text: OsInfo.prettyName }
            }
        }
        SearchField {
            id: search
            Layout.fillWidth: true
            placeholderText: qsTr("Search settings")
            onAccepted: if (root.found.length > 0) root.chosen(root.found[0].key)
        }
        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 2
            boundsBehavior: Flickable.StopAtBounds
            model: root.found
            T.ScrollBar.vertical: ThinScrollBar {}
            delegate: T.ItemDelegate {
                id: row
                required property var modelData
                readonly property bool here: modelData.key === root.current
                width: list.width
                implicitHeight: 44
                hoverEnabled: true
                text: modelData.title
                Accessible.name: text
                onClicked: root.chosen(modelData.key)
                contentItem: RowLayout {
                    spacing: Theme.spaceM
                    AppIcon { Layout.leftMargin: Theme.spaceM; name: row.modelData.icon; size: 26 }
                    AppText { Layout.fillWidth: true; text: row.text; font.weight: row.here ? Font.DemiBold : Font.Normal }
                }
                background: Rectangle {
                    radius: Theme.radiusControl
                    color: row.here ? Qt.alpha(Theme.accent, Theme.dark ? 0.30 : 0.13) : row.hovered ? Theme.cardHover : Qt.alpha(Theme.cardHover, 0)
                    Behavior on color { ColorAnimation { duration: Theme.motionFast } }
                    Rectangle { visible: row.here; x: 0; anchors.verticalCenter: parent.verticalCenter; width: 3; height: 20; radius: 2; color: Theme.accent }
                    FocusRing { visible: row.visualFocus }
                }
            }
            AppText { anchors.horizontalCenter: parent.horizontalCenter; y: Theme.spaceL; visible: list.count === 0; muted: true; text: qsTr("Nothing found") }
        }
    }
}
