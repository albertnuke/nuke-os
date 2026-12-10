// Nuke.Ui. MIT.
pragma ComponentBehavior: Bound
import QtQuick

// Keyboard shortcuts as key caps: "Super+T, Ctrl+Alt+T" or "Super (alone) or
// Alt+F1". Commas, slashes, "or" and words in brackets stay quiet text.
Flow {
    id: root
    property string text
    readonly property var parts: {
        const out = []
        for (const word of text.replace(/,/g, " , ").split(/\s+/)) {
            if (word === "")
                continue
            if (/^[,\/]$|^or$|^\(.*\)$/.test(word))
                out.push({ key: false, text: word === "," ? "or" : word })
            else
                word.split("+").forEach((k, i) => {
                    if (i > 0)
                        out.push({ key: false, text: "+" })
                    out.push({ key: true, text: k })
                })
        }
        return out
    }

    spacing: 5
    Accessible.role: Accessible.StaticText
    Accessible.name: text
    Repeater {
        model: root.parts
        Item {
            id: part
            required property var modelData
            width: modelData.key ? Math.max(26, label.implicitWidth + 14) : label.implicitWidth
            height: 26
            Rectangle {
                anchors.fill: parent
                visible: part.modelData.key
                radius: 6
                color: Theme.border
                Rectangle {
                    anchors.fill: parent
                    anchors.bottomMargin: 2
                    radius: 6
                    color: Theme.cardHover
                    border.color: Theme.border
                }
            }
            AppText {
                id: label
                anchors.centerIn: parent
                anchors.verticalCenterOffset: part.modelData.key ? -1 : 0
                role: "caption"
                muted: !part.modelData.key
                font.weight: part.modelData.key ? Font.DemiBold : Font.Normal
                text: part.modelData.text
            }
        }
    }
}
