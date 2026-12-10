// Nuke Clock: digits that do not jump when they change. MIT.
import QtQuick
import Nuke.Ui

AppText {
    role: "display"
    font.features: { "tnum": 1, "zero": 0 }
    elide: Text.ElideNone
}
