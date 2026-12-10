// Nuke Settings: connections. MIT.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Nuke.Ui

SettingsPage {
    id: root
    required property SystemInfo system
    readonly property var links: system.connections
    Banner {
        Layout.fillWidth: true
        kind: root.links.length > 0 ? "success" : "offline"
        title: root.links.length > 0 ? qsTr("Connected") : qsTr("Not connected")
        text: root.links.length > 0 ? qsTr("This computer is %1 on the network.").arg(root.system.hostName) : qsTr("Plug in a cable or join a Wi-Fi network.")
    }
    Facts {
        visible: root.links.length > 0
        rows: root.links.map(l => ({ label: l.wireless ? qsTr("Wi-Fi (%1)").arg(l.name) : l.name, value: l.address }))
    }
    Tools {
        tools: [
            { program: "nuke-wifi", icon: "network-wireless", title: qsTr("Wi-Fi"), text: qsTr("Find and join wireless networks") },
            { program: "qterminal", args: ["-e", "nmtui"], needs: "nmtui", icon: "preferences-system-network", title: qsTr("Connections"), text: qsTr("Fixed addresses, VPN, work and school networks") }
        ]
    }
}
