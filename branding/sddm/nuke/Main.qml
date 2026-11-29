// Nuke OS login screen (SDDM greeter theme). Original work for Nuke OS, MIT.
// Uses SDDM's greeter API: sddm (login/powerOff/reboot/suspend, loginFailed),
// userModel, sessionModel, config (theme.conf). Qt Quick + Qt Quick Controls,
// every control drawn by this theme (dark, flat, rounded).
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: root
    width: 1920
    height: 1080
    color: "#03060C"

    readonly property color accent: config.accent || "#22D3EE"
    readonly property color accentDim: "#0E7490"
    readonly property color text: "#E6EDF7"
    readonly property color muted: "#94A3B8"
    readonly property color field: "#0C1322"
    readonly property color fieldBorder: "#22304A"
    readonly property color danger: "#FCA5A5"
    readonly property string uiFont: config.font || "Inter"
    property int sessionIndex: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
    property int userIndex: userModel.lastIndex >= 0 ? userModel.lastIndex : 0

    // ---- background: the wallpaper, darkened -------------------------------
    Image {
        anchors.fill: parent
        source: config.background
        fillMode: Image.PreserveAspectCrop
        asynchronous: false
    }
    Rectangle { anchors.fill: parent; color: "#02040A"; opacity: 0.5 }

    Connections {
        target: sddm
        function onLoginFailed() {
            errorText.text = "That password didn't work. Try again."
            password.text = ""
            password.forceActiveFocus()
            shake.start()
        }
        function onLoginSucceeded() { errorText.text = "" }
    }

    function userData(role) {
        return userModel.data(userModel.index(root.userIndex, 0), role)
    }
    function displayName() {
        var r = userData(Qt.UserRole + 2)          // realName
        return r && r.length ? r : (userData(Qt.UserRole + 1) || "")
    }

    // ---- clock and date --------------------------------------------------
    Column {
        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: parent.height * 0.09 }
        spacing: 4
        Text {
            id: clock
            anchors.horizontalCenter: parent.horizontalCenter
            color: root.text
            font { family: root.uiFont; pixelSize: 96; weight: Font.Light }
            text: Qt.formatTime(new Date(), "hh:mm")
        }
        Text {
            id: date
            anchors.horizontalCenter: parent.horizontalCenter
            color: root.muted
            font { family: root.uiFont; pixelSize: 22 }
            text: Qt.formatDate(new Date(), "dddd, d MMMM")
        }
        Timer {
            interval: 1000; running: true; repeat: true
            onTriggered: { clock.text = Qt.formatTime(new Date(), "hh:mm"); date.text = Qt.formatDate(new Date(), "dddd, d MMMM") }
        }
    }

    // ---- user and password -------------------------------------------------
    ColumnLayout {
        id: login
        anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter; verticalCenterOffset: parent.height * 0.06 }
        width: 380
        spacing: 16

        // Avatar: the first letter of the name in a ringed circle.
        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            width: 112; height: 112; radius: 56
            color: "#0F1A2E"
            border { color: root.accent; width: 2 }
            Text {
                anchors.centerIn: parent
                color: root.text
                font { family: root.uiFont; pixelSize: 48; weight: Font.DemiBold }
                text: root.displayName().length ? root.displayName().charAt(0).toUpperCase() : "?"
            }
        }

        // The name; a menu of users when there is more than one.
        Item {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: nameRow.implicitWidth
            implicitHeight: nameRow.implicitHeight
            Row {
                id: nameRow
                spacing: 8
                Text {
                    color: root.text
                    font { family: root.uiFont; pixelSize: 24; weight: Font.DemiBold }
                    text: root.displayName()
                }
                Text {
                    visible: userModel.count > 1
                    anchors.verticalCenter: parent.verticalCenter
                    color: root.muted
                    font { family: root.uiFont; pixelSize: 16 }
                    text: "▾"
                }
            }
            MouseArea {
                anchors.fill: parent
                enabled: userModel.count > 1
                cursorShape: Qt.PointingHandCursor
                onClicked: userMenu.open()
            }
            Popup {
                id: userMenu
                y: parent.height + 8
                x: (parent.width - width) / 2
                width: 280
                padding: 6
                background: Rectangle { color: root.field; radius: 12; border.color: root.fieldBorder }
                contentItem: ListView {
                    implicitHeight: contentHeight
                    model: userModel
                    delegate: ItemDelegate {
                        width: 268
                        contentItem: Text {
                            text: model.realName && model.realName.length ? model.realName : model.name
                            color: root.text
                            font { family: root.uiFont; pixelSize: 16 }
                        }
                        background: Rectangle { radius: 8; color: hovered ? "#16233A" : "transparent" }
                        onClicked: { root.userIndex = index; userMenu.close(); password.forceActiveFocus() }
                    }
                }
            }
        }

        // Password pill with the log-in arrow inside it.
        Item {
            id: fieldBox
            Layout.fillWidth: true
            implicitHeight: 52
            SequentialAnimation {
                id: shake
                loops: 2
                NumberAnimation { target: fieldBox; property: "x"; to: 10; duration: 50 }
                NumberAnimation { target: fieldBox; property: "x"; to: -10; duration: 50 }
                NumberAnimation { target: fieldBox; property: "x"; to: 0; duration: 50 }
            }
            TextField {
                id: password
                anchors.fill: parent
                placeholderText: "Password"
                placeholderTextColor: "#64748B"
                echoMode: TextInput.Password
                color: root.text
                selectionColor: root.accentDim
                font { family: root.uiFont; pixelSize: 17 }
                leftPadding: 22
                rightPadding: 60
                focus: true
                Keys.onReturnPressed: root.doLogin()
                Keys.onEnterPressed: root.doLogin()
                background: Rectangle {
                    radius: 26
                    color: root.field
                    border { width: password.activeFocus ? 2 : 1; color: password.activeFocus ? root.accent : root.fieldBorder }
                }
            }
            Rectangle {
                id: go
                width: 40; height: 40; radius: 20
                anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                color: goArea.pressed ? root.accentDim : (goArea.containsMouse ? "#67E8F9" : root.accent)
                Text {
                    anchors.centerIn: parent
                    text: "→"
                    color: "#03060C"
                    font { family: root.uiFont; pixelSize: 22; weight: Font.Bold }
                }
                MouseArea { id: goArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.doLogin() }
            }
        }

        Text {
            id: errorText
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            color: root.danger
            font { family: root.uiFont; pixelSize: 14 }
            text: ""
        }
    }

    // ---- bottom bar: session (left), power (right) --------------------------
    // (Self-contained: an inline component does not see this file's ids.)
    component FlatButton: Rectangle {
        id: fb
        property alias label: fbText.text
        property string fontFamily: "Inter"
        signal clicked()
        implicitWidth: fbText.implicitWidth + 32
        implicitHeight: 38
        radius: 19
        color: fbArea.pressed ? "#1E2B44" : (fbArea.containsMouse ? "#16233A" : "#0C1322")
        border.color: "#22304A"
        Text {
            id: fbText
            anchors.centerIn: parent
            color: "#E6EDF7"
            font { family: fb.fontFamily; pixelSize: 14 }
        }
        MouseArea { id: fbArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: fb.clicked() }
    }

    FlatButton {
        id: sessionButton
        fontFamily: root.uiFont
        anchors { left: parent.left; bottom: parent.bottom; margins: 32 }
        label: "▣  " + (sessionModel.data(sessionModel.index(root.sessionIndex, 0), Qt.UserRole + 4) || "Session")
        onClicked: sessionMenu.open()
        Popup {
            id: sessionMenu
            y: -height - 8
            width: 300
            padding: 6
            background: Rectangle { color: root.field; radius: 12; border.color: root.fieldBorder }
            contentItem: ListView {
                implicitHeight: contentHeight
                model: sessionModel
                delegate: ItemDelegate {
                    width: 288
                    contentItem: Text {
                        text: model.name
                        color: index === root.sessionIndex ? root.accent : root.text
                        font { family: root.uiFont; pixelSize: 15 }
                    }
                    background: Rectangle { radius: 8; color: hovered ? "#16233A" : "transparent" }
                    onClicked: { root.sessionIndex = index; sessionMenu.close(); password.forceActiveFocus() }
                }
            }
        }
    }

    Row {
        anchors { right: parent.right; bottom: parent.bottom; margins: 32 }
        spacing: 10
        FlatButton { fontFamily: root.uiFont; label: "Suspend"; visible: sddm.canSuspend; onClicked: sddm.suspend() }
        FlatButton { fontFamily: root.uiFont; label: "Restart"; visible: sddm.canReboot; onClicked: sddm.reboot() }
        FlatButton { fontFamily: root.uiFont; label: "Shut down"; visible: sddm.canPowerOff; onClicked: sddm.powerOff() }
    }

    function doLogin() {
        errorText.text = ""
        sddm.login(root.userData(Qt.UserRole + 1), password.text, root.sessionIndex)
    }

    Component.onCompleted: password.forceActiveFocus()
}
