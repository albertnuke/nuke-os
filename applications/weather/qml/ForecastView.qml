// Nuke Weather. MIT.
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import Nuke.Ui

// The chosen place: banner, hero card, next 24 hours, next 7 days; or, with
// nothing to show yet, a spinner or what went wrong.
Item {
    id: root
    required property Weather weather
    property bool startAtEnd: false

    Keys.onUpPressed: bar.decrease()
    Keys.onDownPressed: bar.increase()
    Connections {
        target: root.weather
        function onPlacesChanged(): void { flick.contentY = 0 }
    }

    Column {
        anchors.centerIn: parent
        visible: !root.weather.hasForecast && root.weather.loading
        spacing: Theme.spaceL
        BusySpinner { anchors.horizontalCenter: parent.horizontalCenter; size: 40; running: parent.visible }
        AppText { muted: true; text: qsTr("Getting the forecast…") }
    }

    EmptyState {
        anchors.centerIn: parent
        width: Math.min(parent.width - 2 * Theme.spaceXl, 480)
        visible: !root.weather.hasForecast && !root.weather.loading
        iconName: root.weather.problem === "offline" ? "nuke:offline" : "dialog-error-symbolic"
        error: true
        title: root.weather.problem === "offline" ? qsTr("You appear to be offline") : qsTr("No forecast right now")
        text: root.weather.problemText
        actionText: qsTr("Try again")
        onAction: root.weather.refresh()
    }

    Flickable {
        id: flick
        anchors.fill: parent
        visible: root.weather.hasForecast
        contentHeight: page.implicitHeight + 2 * page.margin
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        T.ScrollBar.vertical: ThinScrollBar { id: bar; stepSize: 0.1 }
        function settle(): void {
            if (root.startAtEnd)
                contentY = Math.max(0, contentHeight - height)
        }
        onContentHeightChanged: settle()
        onHeightChanged: settle()

        ColumnLayout {
            id: page
            readonly property int margin: flick.width < 640 ? Theme.spaceL : Theme.spaceXl
            x: Math.round((flick.width - width) / 2)
            y: margin
            width: Math.min(flick.width - 2 * margin, 1040)
            spacing: Theme.spaceM

            Banner {
                Layout.fillWidth: true
                visible: root.weather.problem !== ""
                kind: root.weather.problem === "offline" ? "offline" : "error"
                title: root.weather.problem === "offline" ? qsTr("You appear to be offline") : qsTr("Could not refresh")
                text: qsTr("Showing the saved forecast. Last updated %1.").arg(root.weather.updated)
                      + (root.weather.problem === "offline" ? "" : " " + root.weather.problemText)
                actionText: qsTr("Try again")
                onAction: root.weather.refresh()
            }
            HeroCard {
                Layout.fillWidth: true
                current: root.weather.current
            }
            SectionHeader {
                Layout.fillWidth: true
                Layout.topMargin: Theme.spaceM
                visible: hours.visible
                text: qsTr("Next 24 hours")
                detail: qsTr("Local time %1").arg(root.weather.current.localTime ?? "")
            }
            HourStrip {
                id: hours
                Layout.fillWidth: true
                visible: count > 0
                hours: root.weather.hours
            }
            SectionHeader {
                Layout.fillWidth: true
                Layout.topMargin: Theme.spaceM
                visible: days.visible
                text: qsTr("7-day forecast")
            }
            DayList {
                id: days
                Layout.fillWidth: true
                visible: count > 0
                days: root.weather.days
            }
        }
    }
}
