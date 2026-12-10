// Nuke Settings: this system and this computer. MIT.
import QtQuick
import QtQuick.Layouts
import Nuke.Ui

SettingsPage {
    id: root
    required property SystemInfo system
    BrandHero {
        Layout.fillWidth: true
        implicitHeight: 232
        title: OsInfo.version === "" ? OsInfo.prettyName : qsTr("Version %1").arg(OsInfo.version)
        text: qsTr("An independent Linux system, built from source.")
        PushButton { visible: Programs.has("nuke-welcome"); text: qsTr("Credits"); onClicked: Programs.start("nuke-welcome", ["--view", "credits"]) }
    }
    SectionHeader { Layout.fillWidth: true; text: qsTr("This computer") }
    Facts {
        rows: [
            { label: qsTr("Name"), value: root.system.hostName },
            { label: qsTr("Processor"), value: root.system.processor },
            { label: qsTr("Memory"), value: root.system.memory },
            { label: qsTr("System disk"), value: root.system.disk }
        ]
    }
    SectionHeader { Layout.fillWidth: true; text: qsTr("System") }
    Facts {
        rows: [
            { label: qsTr("System"), value: OsInfo.prettyName },
            { label: qsTr("Build"), value: OsInfo.value("BUILD_ID", "") },
            { label: qsTr("Kernel"), value: root.system.kernel + " (" + root.system.architecture + ")" },
            { label: qsTr("Desktop"), value: qsTr("LXQt on labwc, Qt %1").arg(root.system.qtVersion) }
        ].filter(r => r.value !== "")
    }
}
