// Nuke Weather. MIT.
import QtQuick
import QtQuick.Layouts
import Nuke.Ui

AppWindow {
    id: win
    // Set from the command line (main.cpp).
    property string startCity
    property string startSearch
    property bool startAtEnd: false
    property bool searchOpen: false
    readonly property bool searching: searchOpen || !weather.hasPlace

    title: weather.hasPlace ? qsTr("%1 – Weather").arg(weather.place.name) : qsTr("Weather")

    function openSearch(): void {
        searchOpen = true
        searchView.start("")
    }

    Component.onCompleted: {
        if (startCity !== "") {
            weather.openCity(startCity)
        } else if (startSearch !== "") {
            searchOpen = true
            searchView.start(startSearch)
        } else if (searching) {
            searchView.start("")
        }
    }

    Weather { id: weather }

    Shortcut { sequences: [StandardKey.Find]; onActivated: win.openSearch() }
    Shortcut { sequences: [StandardKey.Refresh, "Ctrl+R"]; onActivated: weather.refresh() }
    Shortcut { sequences: [StandardKey.Quit]; onActivated: win.close() }
    Shortcut { sequences: [StandardKey.Cancel]; enabled: win.searchOpen && weather.hasPlace; onActivated: win.searchOpen = false }

    header: HeaderBar {
        title: win.searching ? (weather.hasPlace ? qsTr("Places") : qsTr("Weather")) : weather.place.name
        subtitle: win.searching ? "" : weather.place.region
        iconName: win.searching ? "" : "mark-location-symbolic"
        backVisible: win.searching && weather.hasPlace
        onBack: win.searchOpen = false

        IconButton {
            visible: !win.searching
            iconName: "edit-find-symbolic"
            text: qsTr("Find a place")
            onClicked: win.openSearch()
        }
        IconButton {
            visible: !win.searching
            iconName: "view-refresh-symbolic"
            text: qsTr("Refresh")
            busy: weather.loading
            enabled: !weather.loading
            onClicked: weather.refresh()
        }
        SegmentedControl {
            options: ["°C", "°F"]
            names: [qsTr("Celsius and km/h"), qsTr("Fahrenheit and mph")]
            currentIndex: weather.imperial ? 1 : 0
            onActivated: index => weather.imperial = index === 1
        }
    }

    // A hidden view is also disabled, so that it cannot keep the keyboard.
    onSearchingChanged: searching ? searchView.focusField() : forecastView.forceActiveFocus()

    ForecastView {
        id: forecastView
        anchors.fill: parent
        visible: !win.searching
        enabled: visible
        focus: true
        weather: weather
        startAtEnd: win.startAtEnd
    }
    SearchView {
        id: searchView
        anchors.fill: parent
        visible: win.searching
        enabled: visible
        weather: weather
        onChosen: win.searchOpen = false
    }

    footer: Rectangle {
        implicitHeight: 36
        color: Theme.window
        Divider { anchors { left: parent.left; right: parent.right; top: parent.top } }
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theme.spaceL
            anchors.rightMargin: Theme.spaceL
            AttributionFooter {
                Layout.fillWidth: true
                text: qsTr("Weather data by Open-Meteo.com")
                link: "https://open-meteo.com/"
                note: "CC BY 4.0"
            }
            AppText {
                visible: !win.searching && weather.hasForecast
                role: "caption"
                muted: true
                text: qsTr("Last updated %1").arg(weather.updated)
            }
        }
    }
}
