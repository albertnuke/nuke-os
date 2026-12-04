// Nuke OS login screen (SDDM greeter theme). Original work for Nuke OS, MIT.
// Uses SDDM's greeter API: sddm (login/powerOff/reboot/suspend, loginFailed),
// userModel, sessionModel, config (theme.conf). Qt Quick + Qt Quick Controls,
// every control drawn by this theme. Look: palette "Ion" (branding/README.md):
// the blue wallpaper, a big stacked clock (hours over minutes, the date small
// above), a Graphite glass card with the user and password, Ion Blue accent.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: root
    width: 1920
    height: 1080
    color: "#04105E"

    readonly property color accent: config.accent || "#1F6BFF"
    readonly property color accentDim: "#1A56D6"
    readonly property color accentHover: "#3D82FF"
    readonly property color text: "#E8ECF4"
    readonly property color muted: "#9AA3B2"
    readonly property color glass: "#C71C1F26"      // Graphite at 78 %
    readonly property color field: "#252A33"
    readonly property color fieldBorder: "#343A46"
    readonly property color hover: "#2C313B"
    readonly property color danger: "#FF8A8E"
    readonly property string uiFont: config.font || "Inter"
    // The stacked clock follows the screen: about 15 % of its height
    // (120 px at 800 lines, 162 px at 1080), never smaller than 96 px.
    readonly property int clockSize: Math.max(96, Math.round(height * 0.15))
    property int sessionIndex: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
    property int userIndex: userModel.lastIndex >= 0 ? userModel.lastIndex : 0

    // ---- background: the wallpaper, lightly dimmed ---------------------------
    Image {
        anchors.fill: parent
        source: config.background
        fillMode: Image.PreserveAspectCrop
        asynchronous: false
    }
    Rectangle { anchors.fill: parent; color: "#020726"; opacity: 0.28 }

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

    // ---- stacked clock: the date small, hours over minutes ------------------
    Column {
        id: clockBox
        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: parent.height * 0.06 }
        spacing: 0
        Text {
            id: date
            anchors.horizontalCenter: parent.horizontalCenter
            bottomPadding: Math.round(root.clockSize * 0.08)
            color: root.text
            opacity: 0.88
            font { family: root.uiFont; pixelSize: Math.max(17, Math.round(root.clockSize * 0.14)); weight: Font.Medium; letterSpacing: 0.3 }
            text: Qt.formatDate(new Date(), "dddd, d MMMM")
        }
        // Light digits, tightly stacked (the line box is a little smaller
        // than the font size, as the digits have no descenders).
        Text {
            id: hours
            anchors.horizontalCenter: parent.horizontalCenter
            color: root.text
            font { family: root.uiFont; pixelSize: root.clockSize; weight: Font.Light; letterSpacing: -2 }
            lineHeightMode: Text.FixedHeight
            lineHeight: Math.round(root.clockSize * 0.9)
            text: Qt.formatTime(new Date(), "hh")
        }
        Text {
            id: minutes
            anchors.horizontalCenter: parent.horizontalCenter
            color: root.text
            font { family: root.uiFont; pixelSize: root.clockSize; weight: Font.Light; letterSpacing: -2 }
            lineHeightMode: Text.FixedHeight
            lineHeight: Math.round(root.clockSize * 0.9)
            text: Qt.formatTime(new Date(), "mm")
        }
        Timer {
            interval: 1000; running: true; repeat: true
            onTriggered: {
                var now = new Date()
                hours.text = Qt.formatTime(now, "hh")
                minutes.text = Qt.formatTime(now, "mm")
                date.text = Qt.formatDate(now, "dddd, d MMMM")
            }
        }
    }

    // ---- user and password -------------------------------------------------
    // A soft shadow under the card: six widening, fading layers pushed down
    // a little (no QtGraphicalEffects/MultiEffect needed).
    Repeater {
        model: 6
        Rectangle {
            required property int index
            x: login.x - 28 - (index + 1) * 3
            y: login.y - 28 - (index + 1) * 3 + 6 + index * 2
            width: login.width + 56 + (index + 1) * 6
            height: login.height + 56 + (index + 1) * 6
            radius: 18 + (index + 1) * 3
            color: "#000000"
            opacity: 0.07 - index * 0.009
        }
    }

    // The glass card behind the user and password.
    Rectangle {
        anchors { fill: login; margins: -28 }
        radius: 18
        color: root.glass
        border { color: "#24FFFFFF"; width: 1 }
    }

    ColumnLayout {
        id: login
        anchors { horizontalCenter: parent.horizontalCenter; top: clockBox.bottom; topMargin: Math.max(44, parent.height * 0.055) }
        width: 360
        spacing: 14

        // Avatar: the first letter of the name in a ringed circle.
        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            width: 88; height: 88; radius: 44
            color: root.accent
            border { color: "#40FFFFFF"; width: 2 }
            Text {
                anchors.centerIn: parent
                color: root.text
                font { family: root.uiFont; pixelSize: 38; weight: Font.DemiBold }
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
                    font { family: root.uiFont; pixelSize: 21; weight: Font.DemiBold }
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
                background: Rectangle { color: "#1C1F26"; radius: 14; border.color: root.fieldBorder }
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
                        background: Rectangle { radius: 9; color: hovered ? root.hover : "transparent" }
                        onClicked: { root.userIndex = index; userMenu.close(); password.forceActiveFocus() }
                    }
                }
            }
        }

        // Password pill with the log-in arrow inside it.
        Item {
            id: fieldBox
            Layout.fillWidth: true
            implicitHeight: 50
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
                placeholderTextColor: "#6B7280"
                echoMode: TextInput.Password
                color: root.text
                selectionColor: root.accentDim
                font { family: root.uiFont; pixelSize: 16 }
                leftPadding: 18
                rightPadding: 60
                focus: true
                Keys.onReturnPressed: root.doLogin()
                Keys.onEnterPressed: root.doLogin()
                background: Rectangle {
                    radius: 12
                    color: root.field
                    border { width: password.activeFocus ? 2 : 1; color: password.activeFocus ? root.accent : root.fieldBorder }
                }
            }
            Rectangle {
                id: go
                width: 38; height: 38; radius: 9
                anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                color: goArea.pressed ? root.accentDim : (goArea.containsMouse ? root.accentHover : root.accent)
                Text {
                    anchors.centerIn: parent
                    text: "→"
                    color: "#FFFFFF"
                    font { family: root.uiFont; pixelSize: 20; weight: Font.Bold }
                }
                MouseArea { id: goArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.doLogin() }
            }
        }

        Text {
            id: errorText
            Layout.fillWidth: true
            visible: text.length > 0          // no empty line at the card's foot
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
        // "", "suspend" (moon), "restart" (open arrow circle), "power"
        property string glyph: ""
        signal clicked()
        implicitWidth: fbText.implicitWidth + (glyph.length ? 54 : 32)
        implicitHeight: 38
        radius: 19
        color: fbArea.pressed ? "#E61F6BFF" : (fbArea.containsMouse ? "#E02C313B" : "#C71C1F26")
        border.color: "#24FFFFFF"
        // The glyph, drawn as 1.8 px Frost lines in a 16 px box.
        Canvas {
            id: fbGlyph
            visible: fb.glyph.length > 0
            width: 16; height: 16
            anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
            onPaint: {
                var c = getContext("2d")
                c.reset()
                c.strokeStyle = "#E8ECF4"; c.fillStyle = "#E8ECF4"
                c.lineWidth = 1.8; c.lineCap = "round"; c.lineJoin = "round"
                c.beginPath()
                if (fb.glyph === "power") {
                    c.arc(8, 9, 6, -Math.PI * 0.30, Math.PI * 1.30, false)
                    c.moveTo(8, 1.5); c.lineTo(8, 8)
                    c.stroke()
                } else if (fb.glyph === "restart") {
                    c.arc(8, 8.5, 6, -Math.PI * 0.45, Math.PI * 1.25, false)
                    c.stroke()
                    c.beginPath(); c.moveTo(4.5, 1.2); c.lineTo(9.6, 2.6); c.lineTo(5.6, 6.2); c.closePath(); c.fill()
                } else if (fb.glyph === "suspend") {
                    // crescent: the outer circle's lit side, back along an
                    // inner circle (they cross at angles 0.203 / -1.774)
                    c.arc(8, 8, 6.5, 0.203, 4.509, false)
                    c.arc(11.5, 4.5, 5.6, -2.604, -5.250, true)
                    c.closePath()
                    c.fill()
                }
            }
            Component.onCompleted: requestPaint()
        }
        Text {
            id: fbText
            anchors { verticalCenter: parent.verticalCenter
                      horizontalCenter: fb.glyph.length ? undefined : parent.horizontalCenter
                      left: fb.glyph.length ? fbGlyph.right : undefined; leftMargin: 8 }
            color: "#E8ECF4"
            font { family: fb.fontFamily; pixelSize: 14 }
        }
        MouseArea { id: fbArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: fb.clicked() }
    }

    FlatButton {
        id: sessionButton
        fontFamily: root.uiFont
        anchors { left: parent.left; bottom: parent.bottom; margins: 32 }
        label: (sessionModel.data(sessionModel.index(root.sessionIndex, 0), Qt.UserRole + 4) || "Session")
        onClicked: sessionMenu.open()
        Popup {
            id: sessionMenu
            y: -height - 8
            width: 300
            padding: 6
            background: Rectangle { color: "#1C1F26"; radius: 14; border.color: root.fieldBorder }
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
                    background: Rectangle { radius: 9; color: hovered ? root.hover : "transparent" }
                    onClicked: { root.sessionIndex = index; sessionMenu.close(); password.forceActiveFocus() }
                }
            }
        }
    }

    Row {
        anchors { right: parent.right; bottom: parent.bottom; margins: 32 }
        spacing: 10
        FlatButton { fontFamily: root.uiFont; label: "Suspend"; glyph: "suspend"; visible: sddm.canSuspend; onClicked: sddm.suspend() }
        FlatButton { fontFamily: root.uiFont; label: "Restart"; glyph: "restart"; visible: sddm.canReboot; onClicked: sddm.reboot() }
        FlatButton { fontFamily: root.uiFont; label: "Shut down"; glyph: "power"; visible: sddm.canPowerOff; onClicked: sddm.powerOff() }
    }

    function doLogin() {
        errorText.text = ""
        sddm.login(root.userData(Qt.UserRole + 1), password.text, root.sessionIndex)
    }

    Component.onCompleted: password.forceActiveFocus()
}
