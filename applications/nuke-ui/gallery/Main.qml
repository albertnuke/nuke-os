// nuke-ui-gallery. MIT.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import Nuke.Ui

AppWindow {
    id: win
    property string themeMode: "auto"
    property bool startAtEnd: false

    width: 1180
    height: 860
    title: "Nuke design kit"
    Component.onCompleted: Theme.mode = themeMode

    component Swatch: ColumnLayout {
        id: swatch
        required property string name
        required property color tone
        spacing: 3
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 44
            radius: Theme.radiusControl
            color: swatch.tone
            border.color: Theme.border
        }
        AppText { Layout.fillWidth: true; role: "caption"; text: swatch.name; font.weight: Font.Medium }
        AppText {
            Layout.fillWidth: true
            role: "caption"
            muted: true
            text: swatch.tone.toString().toUpperCase()
            font.family: Theme.monoFamily
            font.pixelSize: 11
        }
    }

    header: HeaderBar {
        title: "Nuke design kit"
        subtitle: Theme.dark ? "Ion, dark" : "Ion Light"
        SegmentedControl {
            options: ["Dark", "Light"]
            currentIndex: Theme.dark ? 0 : 1
            onActivated: index => Theme.mode = index === 0 ? "dark" : "light"
        }
        IconButton { iconName: "edit-find-symbolic"; text: "Search" }
        IconButton { iconName: "view-refresh-symbolic"; text: "Refresh" }
    }

    Flickable {
        id: flick
        anchors.fill: parent
        contentHeight: page.implicitHeight + 2 * Theme.spaceXl
        boundsBehavior: Flickable.StopAtBounds
        T.ScrollBar.vertical: ThinScrollBar {}
        onContentHeightChanged: if (win.startAtEnd) contentY = Math.max(0, contentHeight - height)
        onHeightChanged: if (win.startAtEnd) contentY = Math.max(0, contentHeight - height)

        ColumnLayout {
            id: page
            x: Theme.spaceXl
            y: Theme.spaceXl
            width: flick.width - 2 * Theme.spaceXl
            spacing: Theme.spaceM

            SectionHeader { Layout.fillWidth: true; text: "Colours"; detail: "tokens.json" }
            Card {
                Layout.fillWidth: true
                GridLayout {
                    anchors.fill: parent
                    columns: 10
                    columnSpacing: Theme.spaceS
                    rowSpacing: Theme.spaceM
                    Repeater {
                        model: ["window", "card", "cardHover", "field", "border", "text", "textMuted", "accent",
                            "accentHover", "accentPressed", "link", "danger", "dangerText", "success", "warning",
                            "heroDayTop", "heroNightTop", "heroDullTop", "dataCold", "dataHot"]
                        Swatch {
                            required property string modelData
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1   // equal columns
                            name: modelData
                            tone: Theme[modelData]
                        }
                    }
                }
            }

            GridLayout {
                Layout.fillWidth: true
                Layout.topMargin: Theme.spaceM
                columns: 2
                columnSpacing: Theme.spaceXl
                rowSpacing: Theme.spaceM

                SectionHeader { Layout.fillWidth: true; Layout.preferredWidth: 1; text: "Type"; detail: "Inter" }
                SectionHeader { Layout.fillWidth: true; Layout.preferredWidth: 1; text: "Buttons and choices" }
                Card {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.fillHeight: true
                    ColumnLayout {
                        anchors.fill: parent
                        spacing: Theme.spaceXs
                        AppText { role: "display"; text: "21°" }
                        AppText { role: "title"; text: "Title, 24 semibold" }
                        AppText { role: "heading"; text: "Heading, 16 semibold" }
                        AppText { text: "Body, 14: graphite surfaces, one bright accent." }
                        AppText { role: "caption"; muted: true; text: "Caption, 12: details and footers" }
                        Item { Layout.fillHeight: true }
                    }
                }
                Card {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.fillHeight: true
                    ColumnLayout {
                        anchors.fill: parent
                        spacing: Theme.spaceM
                        RowLayout {
                            spacing: Theme.spaceS
                            PushButton { variant: "flat"; text: "Flat" }
                            PushButton { text: "Secondary" }
                            PushButton { variant: "destructive"; text: "Remove"; iconName: "user-trash-symbolic" }
                            PushButton { variant: "primary"; text: "Primary" }
                        }
                        RowLayout {
                            spacing: Theme.spaceS
                            PushButton { text: "Disabled"; enabled: false }
                            PushButton { variant: "primary"; text: "Disabled"; enabled: false }
                            Item {
                                implicitWidth: focused.implicitWidth
                                implicitHeight: focused.implicitHeight
                                PushButton { id: focused; text: "Focus ring" }
                                FocusRing {}
                            }
                        }
                        RowLayout {
                            spacing: Theme.spaceXl
                            SegmentedControl {
                                id: units
                                options: ["°C", "°F"]
                                names: ["Celsius", "Fahrenheit"]
                                onActivated: index => currentIndex = index
                            }
                            Toggle { text: "On"; checked: true }
                            Toggle { text: "Off" }
                            BusySpinner { size: 24 }
                        }
                        Item { Layout.fillHeight: true }
                    }
                }

                SectionHeader { Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.topMargin: Theme.spaceM; text: "Fields" }
                SectionHeader { Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.topMargin: Theme.spaceM; text: "Rows" }
                Card {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.fillHeight: true
                    ColumnLayout {
                        anchors.fill: parent
                        spacing: Theme.spaceM
                        SearchField { Layout.fillWidth: true; placeholderText: "Search for a city" }
                        SearchField { Layout.fillWidth: true; text: "Toronto" }
                        InputField { Layout.fillWidth: true; text: "Not a valid name"; error: true }
                        Item { Layout.fillHeight: true }
                    }
                }
                Card {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.fillHeight: true
                    padding: Theme.spaceS
                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 2
                        ListRow { Layout.fillWidth: true; iconName: "mark-location-symbolic"; text: "Current row"; subtitle: "Ontario, Canada"; highlighted: true }
                        ListRow { Layout.fillWidth: true; iconName: "mark-location-symbolic"; text: "Another row"; subtitle: "With an action"
                            IconButton { iconName: "user-trash-symbolic"; text: "Remove"; ink: Theme.textMuted } }
                        ListRow { Layout.fillWidth: true; text: "One line only"
                            AppIcon { name: "go-next-symbolic"; color: Theme.textMuted } }
                        Item { Layout.fillHeight: true }
                    }
                }
            }

            BrandHero { Layout.fillWidth: true; Layout.topMargin: Theme.spaceM; title: "Brand hero"; text: "The Nuke OS banner, for Welcome and About." }
            SectionHeader { Layout.fillWidth: true; Layout.topMargin: Theme.spaceM; text: "Tiles, text and commands" }
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spaceM
                ActionTile { Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.fillHeight: true; primary: true; iconName: "nuke:package"; text: "Primary tile"; subtitle: "The one main action" }
                ActionTile { Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.fillHeight: true; iconName: "preferences-system"; text: "Tile"; subtitle: "Opens something" }
                ActionTile { Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.fillHeight: true; checked: true; iconName: "nuke:region"; text: "Checked tile"; subtitle: "The current choice" }
            }
            EditArea { Layout.fillWidth: true; implicitHeight: 88; text: "Text of many lines.\nIt scrolls when it is longer than its box." }
            CommandLine { Layout.fillWidth: true; command: "nuke install org.videolan.VLC" }

            SectionHeader { Layout.fillWidth: true; Layout.topMargin: Theme.spaceM; text: "Banners" }
            GridLayout {
                Layout.fillWidth: true
                columns: 2
                columnSpacing: Theme.spaceM
                rowSpacing: Theme.spaceM
                Banner { Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.fillHeight: true; title: "Information"; text: "Something worth knowing." }
                Banner { Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.fillHeight: true; kind: "success"; title: "Done"; text: "The change was saved." }
                Banner { Layout.fillWidth: true; Layout.preferredWidth: 1; kind: "offline"; title: "You are offline"; text: "Last updated 14:05."; actionText: "Try again" }
                Banner { Layout.fillWidth: true; Layout.preferredWidth: 1; kind: "error"; title: "Could not refresh"; text: "The server did not answer."; actionText: "Try again" }
            }

            SectionHeader { Layout.fillWidth: true; Layout.topMargin: Theme.spaceM; text: "Empty and error states" }
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spaceM
                Card {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    padding: Theme.spaceXl
                    EmptyState { anchors.fill: parent; iconName: "edit-find-symbolic"; title: "Nothing here yet"; text: "Say what belongs here and how to add it."; actionText: "Add something" }
                }
                Card {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    padding: Theme.spaceXl
                    EmptyState { anchors.fill: parent; iconName: "dialog-error-symbolic"; error: true; title: "That did not work"; text: "Say what failed and what to try."; actionText: "Try again" }
                }
            }

            SectionHeader { Layout.fillWidth: true; Layout.topMargin: Theme.spaceM; text: "Glyphs"; detail: "drawn when the icon theme has no such icon" }
            Card {
                Layout.fillWidth: true
                Flow {
                    anchors.fill: parent
                    spacing: Theme.spaceL
                    Repeater {
                        model: ["search", "refresh", "back", "forward", "close", "check", "add", "trash", "info", "warning", "error",
                            "offline", "location", "sun", "moon", "wind", "humidity", "thermometer", "pressure", "rain", "sunrise", "sunset",
                            "copy", "save", "screen", "window", "region", "play", "pause", "reset", "flag", "clock", "note", "minus", "package"]
                        AppIcon { required property string modelData; name: "nuke:" + modelData; size: 24 }
                    }
                }
            }
            AttributionFooter { Layout.fillWidth: true; text: "Nuke OS"; link: "https://github.com/albertnuke/nuke-os"; note: "· MIT" }
        }
    }
}
