// Nuke OS login screen (SDDM greeter theme). Original work for Nuke OS, MIT.
// Uses SDDM's greeter API: sddm (login/powerOff/reboot/suspend, loginFailed),
// userModel, sessionModel, config (theme.conf). Qt Quick + Qt Quick Controls only.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: root
    width: 1920
    height: 1080
    color: "#0B1220"

    readonly property color accent: config.accent || "#22D3EE"
    readonly property color text: "#E6EDF7"
    readonly property color muted: "#8FA3BF"
    readonly property color surface: "#111A2E"
    property int sessionIndex: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0

    Image {
        anchors.fill: parent
        source: config.background
        fillMode: Image.PreserveAspectCrop
        asynchronous: false
    }
    Rectangle { anchors.fill: parent; color: "#0B1220"; opacity: 0.35 }

    Connections {
        target: sddm
        function onLoginFailed() {
            errorText.text = "Login failed. Check the password and try again."
            password.text = ""
            password.forceActiveFocus()
        }
        function onLoginSucceeded() { errorText.text = "" }
    }

    // Clock, top right.
    Column {
        anchors { top: parent.top; right: parent.right; margins: 48 }
        spacing: 2
        Text {
            id: clock
            anchors.right: parent.right
            color: root.text
            font { family: "DejaVu Sans"; pixelSize: 64; weight: Font.Light }
            text: Qt.formatTime(new Date(), "hh:mm")
        }
        Text {
            id: date
            anchors.right: parent.right
            color: root.muted
            font { family: "DejaVu Sans"; pixelSize: 20 }
            text: Qt.formatDate(new Date(), "dddd, d MMMM")
        }
        Timer {
            interval: 1000; running: true; repeat: true
            onTriggered: { clock.text = Qt.formatTime(new Date(), "hh:mm"); date.text = Qt.formatDate(new Date(), "dddd, d MMMM") }
        }
    }

    // Login card.
    Rectangle {
        id: card
        width: 440
        height: column.implicitHeight + 64
        anchors.centerIn: parent
        radius: 18
        color: root.surface
        opacity: 0.92
        border.color: "#1E3A52"
        border.width: 1

        ColumnLayout {
            id: column
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 32 }
            spacing: 14

            Image {
                Layout.alignment: Qt.AlignHCenter
                source: config.logo
                sourceSize.width: 112
                sourceSize.height: 112
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                color: root.text
                font { family: "DejaVu Sans"; pixelSize: 26; weight: Font.Bold }
                text: "Welcome to Nuke OS"
            }

            ComboBox {
                id: user
                Layout.fillWidth: true
                model: userModel
                textRole: "realName"
                currentIndex: userModel.lastIndex >= 0 ? userModel.lastIndex : 0
                font.pixelSize: 16
                // realName may be empty: fall back to the login name.
                displayText: {
                    var r = userModel.data(userModel.index(currentIndex, 0), Qt.UserRole + 2)
                    return r && r.length ? r : (userModel.data(userModel.index(currentIndex, 0), Qt.UserRole + 1) || "")
                }
            }
            TextField {
                id: password
                Layout.fillWidth: true
                placeholderText: "Password"
                echoMode: TextInput.Password
                font.pixelSize: 16
                focus: true
                Keys.onReturnPressed: root.doLogin()
                Keys.onEnterPressed: root.doLogin()
            }
            Button {
                id: loginButton
                Layout.fillWidth: true
                text: "Log in"
                font { pixelSize: 16; weight: Font.Bold }
                onClicked: root.doLogin()
                contentItem: Text {
                    text: loginButton.text; font: loginButton.font; color: "#0B1220"
                    horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                }
                background: Rectangle { radius: 10; color: loginButton.down ? "#0EA5E9" : root.accent; implicitHeight: 44 }
            }
            Text {
                id: errorText
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                color: "#FCA5A5"
                font.pixelSize: 14
                text: ""
            }
        }
    }

    // Session selector, bottom left; power buttons, bottom right.
    RowLayout {
        anchors { left: parent.left; bottom: parent.bottom; margins: 36 }
        spacing: 10
        Text { text: "Session"; color: root.muted; font.pixelSize: 15 }
        ComboBox {
            id: session
            model: sessionModel
            textRole: "name"
            currentIndex: root.sessionIndex
            onActivated: root.sessionIndex = currentIndex
            implicitWidth: 260
        }
    }
    RowLayout {
        anchors { right: parent.right; bottom: parent.bottom; margins: 36 }
        spacing: 10
        Button { text: "Suspend"; visible: sddm.canSuspend; onClicked: sddm.suspend() }
        Button { text: "Restart"; visible: sddm.canReboot; onClicked: sddm.reboot() }
        Button { text: "Shut down"; visible: sddm.canPowerOff; onClicked: sddm.powerOff() }
    }

    function doLogin() {
        errorText.text = ""
        var name = userModel.data(userModel.index(user.currentIndex, 0), Qt.UserRole + 1)
        sddm.login(name, password.text, root.sessionIndex)
    }

    Component.onCompleted: password.forceActiveFocus()
}
