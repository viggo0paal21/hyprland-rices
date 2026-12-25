// SDDM theme "rice": the login screen looks like the lock screen (~/.config/hypr/hyprlock.conf):
// clock, date, picture, name and password field at the same places and sizes.
// One file for both looks of the rice, theme.conf decides:
//   glass: blurred wallpaper, rounded corners, round picture, thin light edges, Inter
//   flat:  wallpaper only darkened (no blur), square everything, no edges, JetBrainsMono
//
// SDDM gives the theme these objects:
//   sddm          login(), powerOff(), reboot(), signal loginFailed
//   userModel     users (roles name, realName, icon), lastIndex = last logged in
//   sessionModel  sessions (role name), lastIndex = last used
//   keyboard      capsLock
//   config        the values from theme.conf (always text)

import QtQuick
import QtQuick.Effects

Rectangle {
    id: root
    width: 2560
    height: 1440
    color: "black"

    // ---- values from theme.conf, with the glass look as default ----
    function num(v, fallback) { return (v === undefined || v === "") ? fallback : Number(v) }
    function yes(v, fallback) { return (v === undefined || v === "") ? fallback : String(v) === "true" }
    readonly property real blurAmount: num(config.blur, 0.6)
    readonly property real dimAmount: num(config.dim, 0.4)
    readonly property real radius: num(config.radius, 15)
    readonly property bool roundPicture: yes(config.roundPicture, true)
    readonly property bool edges: yes(config.edges, true)
    readonly property string fontName: config.font !== undefined && config.font !== "" ? config.font : "Inter"

    // ---- colors (same as hyprlock) ----
    readonly property color glass: "#33000000"     // 20 % black, like inner_color in hyprlock
    readonly property color hairline: "#26ffffff"  // thin edge, 15 % white
    readonly property color subtle: "#bfffffff"    // small text, 75 % white
    readonly property int maxDots: 22              // this many dots fit into the field

    // ---- user and session ----
    property int userIndex: userModel.lastIndex >= 0 ? userModel.lastIndex : 0
    property string userName: ""
    property string realName: ""
    property string userIcon: ""
    property int sessionIndex: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
    property var sessionNames: []

    // the roles of the models can only be read through delegates: invisible Repeaters
    Repeater {
        model: userModel
        delegate: Item {
            visible: false
            Component.onCompleted: {
                if (index === root.userIndex) {
                    root.userName = model.name
                    root.realName = model.realName
                    root.userIcon = model.icon
                }
            }
        }
    }
    Repeater {
        model: sessionModel
        delegate: Item {
            visible: false
            Component.onCompleted: {
                var names = root.sessionNames.slice()
                names[index] = model.name
                root.sessionNames = names
            }
        }
    }

    // ---- time ----
    property date now: new Date()
    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }

    // ---- log in ----
    function login() {
        if (password.text.length === 0)
            return
        message.text = ""
        sddm.login(root.userName, password.text, root.sessionIndex)
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            password.text = ""
            message.text = "Wrong password"
            shake.restart()
            password.forceActiveFocus()
        }
    }

    // ---- background: the wallpaper (blurred in glass), then darkened ----
    Image {
        id: background
        anchors.fill: parent
        source: config.background
        fillMode: Image.PreserveAspectCrop
        asynchronous: false
        // without blur the picture itself is shown, with blur only through the effect below
        visible: root.blurAmount <= 0
        // wallpaper not readable (missing, wrong rights): the picture inside the theme folder
        onStatusChanged: {
            if (status === Image.Error && source.toString().indexOf("background.jpg") < 0)
                source = "background.jpg"
        }
    }
    Loader {
        anchors.fill: parent
        active: root.blurAmount > 0
        sourceComponent: MultiEffect {
            source: background
            autoPaddingEnabled: false
            blurEnabled: true
            blurMax: 64
            blur: root.blurAmount
        }
    }
    Rectangle {
        anchors.fill: parent
        color: "black"
        opacity: root.dimAmount
    }

    // ---- clock and date ----
    Text {
        id: clock
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -270
        text: Qt.formatTime(root.now, "HH:mm")
        color: "white"
        font.family: root.fontName
        font.pixelSize: 120
        font.weight: Font.Light
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -185
        // English like the Waybar clock, whatever the system language is
        text: root.now.toLocaleDateString(Qt.locale("en_US"), "dddd, dd.MM.")
        color: root.subtle
        font.family: root.fontName
        font.pixelSize: 20
    }

    // ---- picture: round (glass) or square (flat) ----
    Item {
        id: avatar
        width: 96
        height: 96
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -30

        Image {
            id: face
            anchors.fill: parent
            // theme.conf "avatar" first, otherwise the account picture of the system
            source: config.avatar !== undefined && config.avatar !== "" ? config.avatar : root.userIcon
            sourceSize: Qt.size(192, 192)
            fillMode: Image.PreserveAspectCrop
            // square: shown as it is; round: only through the mask below
            visible: !root.roundPicture && status === Image.Ready
        }
        Loader {
            anchors.fill: parent
            active: root.roundPicture
            sourceComponent: Item {
                Rectangle {
                    id: faceMask
                    anchors.fill: parent
                    radius: width / 2
                    visible: false
                    layer.enabled: true
                }
                MultiEffect {
                    anchors.fill: parent
                    source: face
                    maskEnabled: true
                    maskSource: faceMask
                    maskThresholdMin: 0.5
                    maskSpreadAtMin: 1.0
                    visible: face.status === Image.Ready
                }
            }
        }
        // no picture: first letter of the name
        Rectangle {
            anchors.fill: parent
            radius: root.roundPicture ? width / 2 : 0
            color: root.glass
            visible: face.status !== Image.Ready
            Text {
                anchors.centerIn: parent
                text: (root.realName || root.userName || "?").charAt(0).toUpperCase()
                color: "white"
                font.family: root.fontName
                font.pixelSize: 40
                font.weight: Font.Light
            }
        }
        Rectangle {
            anchors.fill: parent
            radius: root.roundPicture ? width / 2 : 0
            color: "transparent"
            border.width: 1
            border.color: root.hairline
            visible: root.edges
        }
    }

    // ---- name ----
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: 42
        text: root.realName !== "" ? root.realName : root.userName
        color: "white"
        font.family: root.fontName
        font.pixelSize: 18
    }

    // ---- password field ----
    Rectangle {
        id: field
        width: 320
        height: 44
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: 110
        radius: root.radius
        color: root.glass
        border.width: root.edges ? 1 : 0
        border.color: password.activeFocus ? "#4dffffff" : root.hairline
        Behavior on border.color { ColorAnimation { duration: 200 } }

        transform: Translate { id: shakeOffset }
        // wrong password: shake sideways for a moment
        SequentialAnimation {
            id: shake
            NumberAnimation { target: shakeOffset; property: "x"; to: -10; duration: 50 }
            NumberAnimation { target: shakeOffset; property: "x"; to: 10; duration: 80 }
            NumberAnimation { target: shakeOffset; property: "x"; to: -6; duration: 80 }
            NumberAnimation { target: shakeOffset; property: "x"; to: 0; duration: 60 }
        }

        TextInput {
            id: password
            anchors.fill: parent
            anchors.leftMargin: 16
            anchors.rightMargin: 16
            verticalAlignment: TextInput.AlignVCenter
            horizontalAlignment: TextInput.AlignHCenter
            echoMode: TextInput.Password
            // own text invisible, the dots are drawn by the Row below
            color: "transparent"
            selectionColor: "transparent"
            selectedTextColor: "transparent"
            font.family: root.fontName
            font.pixelSize: 14
            font.letterSpacing: 3
            clip: true
            focus: true
            cursorDelegate: Item {}   // no line: the dots already show that you are typing
            Keys.onReturnPressed: root.login()
            Keys.onEnterPressed: root.login()
            // one entry per character in dotModel: new dots come in, old ones stay
            onTextChanged: {
                var n = Math.min(text.length, root.maxDots)
                while (dotModel.count < n) dotModel.append({})
                while (dotModel.count > n) dotModel.remove(dotModel.count - 1)
            }
        }

        // dots like hyprlock: real circles, every new one pops in softly
        ListModel { id: dotModel }
        Row {
            id: dots
            // centered through x with an animation: a new dot makes the row glide to the new middle
            x: (parent.width - width) / 2
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4
            Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            Repeater {
                model: dotModel
                delegate: Rectangle {
                    id: dot
                    width: 9
                    height: 9
                    radius: width / 2
                    color: "white"
                    scale: 0
                    opacity: 0
                    ParallelAnimation {
                        running: true
                        NumberAnimation { target: dot; property: "scale"; to: 1; duration: 180; easing.type: Easing.OutCubic }
                        NumberAnimation { target: dot; property: "opacity"; to: 1; duration: 180; easing.type: Easing.OutCubic }
                    }
                }
            }
        }
        Text {
            anchors.centerIn: parent
            text: "Password"
            color: root.subtle
            font.family: root.fontName
            font.pixelSize: 14
            visible: password.text.length === 0
        }
    }

    // ---- message under the field (wrong password / caps lock) ----
    Text {
        id: message
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: 160
        color: root.subtle
        font.family: root.fontName
        font.pixelSize: 14
        visible: text !== ""
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: 160
        text: "Caps Lock is on"
        color: root.subtle
        font.family: root.fontName
        font.pixelSize: 14
        visible: message.text === "" && typeof keyboard !== "undefined" && keyboard !== null && keyboard.capsLock
    }

    // ---- button: same surface as the password field ----
    component Button: Rectangle {
        id: button
        property alias label: buttonText.text
        signal clicked()
        width: buttonText.implicitWidth + 28
        height: 34
        radius: root.radius
        color: buttonMouse.containsMouse ? "#26ffffff" : root.glass
        border.width: root.edges ? 1 : 0
        border.color: root.hairline
        Behavior on color { ColorAnimation { duration: 150 } }
        Text {
            id: buttonText
            anchors.centerIn: parent
            color: "white"
            font.family: root.fontName
            font.pixelSize: 13
        }
        MouseArea {
            id: buttonMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: button.clicked()
        }
    }

    // bottom left: session (a click switches, if more than one is installed)
    Button {
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.margins: 10
        label: root.sessionNames.length > 0 ? root.sessionNames[root.sessionIndex] : "Session"
        onClicked: {
            if (root.sessionNames.length > 1)
                root.sessionIndex = (root.sessionIndex + 1) % root.sessionNames.length
        }
    }

    // bottom right: restart and shut down
    Row {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 10
        spacing: 10
        Button {
            label: "Restart"
            visible: sddm.canReboot
            onClicked: sddm.reboot()
        }
        Button {
            label: "Shut down"
            visible: sddm.canPowerOff
            onClicked: sddm.powerOff()
        }
    }

    Component.onCompleted: password.forceActiveFocus()
}
