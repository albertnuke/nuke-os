// Nuke Weather. MIT.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Nuke.Ui

// Now: a big temperature on a sky that follows the weather, details below.
Rectangle {
    id: root
    required property var current
    readonly property string mood: current.mood ?? "day"
    readonly property bool narrow: width < 620

    implicitHeight: column.implicitHeight + 2 * Theme.spaceXl
    radius: Theme.radiusHero
    gradient: Gradient {
        GradientStop {
            position: 0
            color: root.mood === "day" ? Theme.heroDayTop : root.mood === "night" ? Theme.heroNightTop : Theme.heroDullTop
        }
        GradientStop {
            position: 1
            color: root.mood === "day" ? Theme.heroDayBottom : root.mood === "night" ? Theme.heroNightBottom : Theme.heroDullBottom
        }
    }

    ColumnLayout {
        id: column
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spaceXl }
        spacing: Theme.spaceXl

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spaceL
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                AppText {
                    Layout.leftMargin: -4     // the digits' own side bearing
                    role: "display"
                    color: Theme.heroInk
                    text: root.current.temperature ?? ""
                }
                AppText {
                    Layout.fillWidth: true
                    role: "title"
                    color: Theme.heroInk
                    text: root.current.condition ?? ""
                    wrapMode: Text.Wrap
                }
                AppText {
                    Layout.fillWidth: true
                    Layout.topMargin: Theme.spaceXs
                    color: Theme.heroInkMuted
                    text: qsTr("Feels like %1  ·  High %2  ·  Low %3").arg(root.current.feelsLike ?? "")
                              .arg(root.current.high ?? "").arg(root.current.low ?? "")
                    wrapMode: Text.Wrap
                }
            }
            AppIcon {
                Layout.alignment: Qt.AlignVCenter
                size: root.narrow ? 104 : 148
                name: root.current.icon ?? ""
                fallback: name === "" ? "" : "qrc:/qt/qml/Nuke/Weather/icons/" + name + ".svg"
            }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: root.narrow ? 2 : 6
            columnSpacing: Theme.spaceS
            rowSpacing: Theme.spaceS
            Repeater {
                model: [
                    { icon: "nuke:wind", label: qsTr("Wind"), value: root.current.wind },
                    { icon: "nuke:humidity", label: qsTr("Humidity"), value: root.current.humidity },
                    { icon: "nuke:rain", label: qsTr("Precipitation"), value: root.current.precipitation },
                    { icon: "nuke:pressure", label: qsTr("Pressure"), value: root.current.pressure },
                    { icon: "nuke:sunrise", label: qsTr("Sunrise"), value: root.current.sunrise },
                    { icon: "nuke:sunset", label: qsTr("Sunset"), value: root.current.sunset }
                ]
                Rectangle {
                    id: stat
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1     // equal columns
                    implicitHeight: details.implicitHeight + 2 * Theme.spaceM
                    radius: Theme.radiusCard
                    color: Qt.alpha(Theme.heroNightBottom, 0.28)
                    Accessible.role: Accessible.StaticText
                    Accessible.name: modelData.label + ": " + (modelData.value ?? "")
                    ColumnLayout {
                        id: details
                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
                        anchors.leftMargin: Theme.spaceM
                        anchors.rightMargin: Theme.spaceS
                        spacing: Theme.spaceXs
                        RowLayout {
                            spacing: 6
                            AppIcon { name: stat.modelData.icon; size: 16; color: Theme.heroInkMuted }
                            AppText { Layout.fillWidth: true; role: "caption"; color: Theme.heroInkMuted; text: stat.modelData.label }
                        }
                        AppText {
                            Layout.fillWidth: true
                            color: Theme.heroInk
                            font.weight: Font.DemiBold
                            text: stat.modelData.value ?? ""
                        }
                    }
                }
            }
        }
    }
}
