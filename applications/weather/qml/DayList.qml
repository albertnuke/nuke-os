// Nuke Weather. MIT.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Nuke.Ui

// One row a day; the bar shows the day's range within the week's.
Card {
    id: root
    required property var days
    readonly property int count: days.length
    readonly property bool narrow: width < 620

    verticalPadding: Theme.spaceS

    function mix(a: color, b: color, t: real): color {
        return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1)
    }
    // Cold up to 0 °C, mild at 13, warm at 23, hot from 33.
    function tone(celsius: real): color {
        if (celsius < 13)
            return mix(Theme.dataCold, Theme.dataMild, Math.max(0, celsius / 13))
        if (celsius < 23)
            return mix(Theme.dataMild, Theme.dataWarm, (celsius - 13) / 10)
        return mix(Theme.dataWarm, Theme.dataHot, Math.min(1, (celsius - 23) / 10))
    }

    contentItem: ColumnLayout {
        spacing: 0
        Repeater {
            model: root.days
            ColumnLayout {
                id: day
                required property var modelData
                required property int index
                Layout.fillWidth: true
                spacing: 0
                Accessible.role: Accessible.ListItem
                Accessible.name: qsTr("%1: %2, high %3, low %4, rain %5").arg(modelData.name).arg(modelData.condition)
                                     .arg(modelData.high).arg(modelData.low).arg(modelData.rainChance)

                Divider { Layout.fillWidth: true; visible: day.index > 0 }
                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 48
                    spacing: Theme.spaceM
                    AppText {
                        Layout.preferredWidth: root.narrow ? 46 : 96
                        text: root.narrow ? day.modelData.shortName : day.modelData.name
                        font.weight: day.index === 0 ? Font.DemiBold : Font.Medium
                    }
                    AppIcon {
                        size: 32
                        name: day.modelData.icon
                        fallback: "qrc:/qt/qml/Nuke/Weather/icons/" + name + ".svg"
                    }
                    AppText {
                        Layout.preferredWidth: 170
                        visible: !root.narrow
                        muted: true
                        text: day.modelData.condition
                    }
                    RowLayout {
                        Layout.preferredWidth: 52
                        Layout.fillWidth: false
                        spacing: Theme.spaceXs
                        AppIcon { name: "nuke:humidity"; size: 13; color: rain.color }
                        AppText {
                            id: rain
                            Layout.fillWidth: true
                            role: "caption"
                            color: day.modelData.wet ? Theme.link : Theme.textMuted
                            text: day.modelData.rainChance
                        }
                    }
                    AppText {
                        Layout.preferredWidth: 36
                        horizontalAlignment: Text.AlignRight
                        muted: true
                        text: day.modelData.low
                    }
                    Rectangle {
                        id: track
                        Layout.fillWidth: true
                        implicitHeight: 6
                        radius: 3
                        color: Theme.dark ? Theme.field : Theme.cardHover
                        Rectangle {
                            visible: day.modelData.hasRange
                            x: day.modelData.from * (track.width - 6)
                            width: Math.max(6, (day.modelData.to - day.modelData.from) * (track.width - 6) + 6)
                            height: parent.height
                            radius: 3
                            gradient: Gradient {
                                orientation: Gradient.Horizontal
                                GradientStop { position: 0; color: root.tone(day.modelData.lowC) }
                                GradientStop { position: 1; color: root.tone(day.modelData.highC) }
                            }
                        }
                    }
                    AppText {
                        Layout.preferredWidth: 36
                        font.weight: Font.DemiBold
                        text: day.modelData.high
                    }
                }
            }
        }
    }
}
