// Nuke Weather. MIT.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import Nuke.Ui

// City search; the saved places while nothing is typed. On the first run it
// is the whole window.
Item {
    id: root
    required property Weather weather
    readonly property bool typing: field.text.trim().length > 1
    readonly property bool firstRun: !weather.hasPlace && !typing
    // (Not list.visible: that is also false while its card is hidden.)
    readonly property bool listed: list.count > 0
    signal chosen()

    function start(text: string): void {
        field.text = text
        weather.search(text, true)
        focusField()
    }
    function focusField(): void {
        field.forceActiveFocus()
    }
    function take(place: var): void {
        weather.choose(place)
        field.clear()
        chosen()
    }

    ColumnLayout {
        width: Math.min(parent.width - 2 * Theme.spaceL, 560)
        anchors.horizontalCenter: parent.horizontalCenter
        // The first run sits a little above the middle.
        y: root.firstRun ? Math.max(Theme.spaceXl, (parent.height - implicitHeight) * 0.42) : Theme.spaceXl
        height: root.firstRun ? implicitHeight : parent.height - 2 * Theme.spaceXl
        spacing: Theme.spaceL

        EmptyState {
            Layout.fillWidth: true
            Layout.bottomMargin: Theme.spaceS
            visible: root.firstRun
            iconName: "weather-few-clouds"
            iconFallback: "qrc:/qt/qml/Nuke/Weather/icons/weather-few-clouds.svg"
            title: qsTr("Where should we look?")
            text: qsTr("Search for a city to see its weather. Your location is never looked up; only the city you pick is remembered, on this computer.")
        }
        SearchField {
            id: field
            Layout.fillWidth: true
            implicitHeight: 44
            placeholderText: qsTr("Search for a city")
            maximumLength: 100
            busy: root.weather.searchState === "busy"
            onTextEdited: root.weather.search(text)
            onTextChanged: if (text === "") root.weather.search("")
            onAccepted: {
                if (root.weather.searchState === "results")
                    root.take(root.weather.results[0])
                else
                    root.weather.search(text, true)
            }
            Keys.onDownPressed: list.forceActiveFocus()
        }

        EmptyState {
            readonly property string state_: root.weather.searchState
            Layout.fillWidth: true
            Layout.topMargin: Theme.spaceXxl
            visible: root.typing && (state_ === "none" || state_ === "offline" || state_ === "error")
            iconName: state_ === "none" ? "edit-find-symbolic" : state_ === "offline" ? "nuke:offline" : "dialog-error-symbolic"
            error: state_ !== "none"
            title: state_ === "none" ? qsTr("No place found") : state_ === "offline" ? qsTr("You appear to be offline") : qsTr("The search did not work")
            text: state_ === "none" ? qsTr("Nothing matches “%1”. Check the spelling or try a larger city nearby.").arg(field.text.trim())
                                    : root.weather.searchProblem
            actionText: state_ === "none" ? "" : qsTr("Try again")
            onAction: root.weather.search(field.text, true)
        }

        SectionHeader {
            Layout.fillWidth: true
            visible: root.listed
            text: root.typing ? qsTr("Results") : qsTr("Saved places")
        }
        Card {
            Layout.fillWidth: true
            Layout.preferredHeight: list.contentHeight + 2 * padding
            Layout.maximumHeight: list.contentHeight + 2 * padding
            Layout.fillHeight: true
            visible: root.listed
            padding: Theme.spaceS
            contentItem: ListView {
                id: list
                clip: true
                spacing: 2
                boundsBehavior: Flickable.StopAtBounds
                activeFocusOnTab: true
                model: root.typing ? root.weather.results : root.weather.places
                T.ScrollBar.vertical: ThinScrollBar {}
                delegate: ListRow {
                    id: row
                    required property var modelData
                    required property int index
                    width: ListView.view.width
                    focus: ListView.isCurrentItem
                    iconName: "mark-location-symbolic"
                    text: modelData.name
                    subtitle: modelData.region
                    onClicked: root.take(modelData)
                    Keys.onReturnPressed: root.take(modelData)
                    IconButton {
                        visible: !root.typing
                        iconName: "user-trash-symbolic"
                        ink: Theme.textMuted
                        text: qsTr("Remove %1").arg(row.modelData.name)
                        onClicked: root.weather.remove(row.modelData)
                    }
                }
            }
        }
        Item { Layout.fillHeight: true; visible: !root.firstRun }
    }
}
