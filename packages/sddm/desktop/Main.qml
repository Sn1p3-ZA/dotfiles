import QtQuick

// Login screen for SDDM: the time, the user, a password field, the session and power.
// Tab moves between the parts, Enter uses them.
Rectangle {
    id: root

    property int session: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
    property string sessionName: ""
    property string problem: ""
    property bool busy: false
    property date now: new Date()

    color: config.background

    function login() {
        if (busy || user.text === "") {
            return
        }
        busy = true
        problem = ""
        sddm.login(user.text, password.text, session)
    }

    Connections {
        target: sddm

        function onLoginFailed() {
            root.busy = false
            root.problem = "Wrong password"
            password.text = ""
            password.forceActiveFocus()
        }

        function onInformationMessage(message) {
            root.problem = message
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: true
        onTriggered: root.now = new Date()
    }

    // Only here to read the names, because the model has no other way to ask
    Repeater {
        id: sessions
        model: sessionModel

        Item {
            required property string name
            required property int index
            readonly property bool chosen: root.session === index
            onChosenChanged: if (chosen) root.sessionName = name
            Component.onCompleted: if (chosen) root.sessionName = name
        }
    }

    component Words: Text {
        color: config.text
        font.family: config.font
        font.pixelSize: 16
    }

    component Field: Rectangle {
        id: field

        property alias text: input.text
        property alias input: input
        property string hint: ""

        width: 320
        height: 48
        radius: Number(config.radius)
        color: config.field
        border.width: 2
        border.color: input.activeFocus ? config.accent : config.border

        TextInput {
            id: input
            anchors.fill: parent
            anchors.leftMargin: 16
            anchors.rightMargin: 16
            verticalAlignment: TextInput.AlignVCenter
            horizontalAlignment: TextInput.AlignHCenter
            clip: true
            color: config.text
            selectionColor: config.accent
            font.family: config.font
            font.pixelSize: 16
            onAccepted: root.login()
        }

        Words {
            visible: input.text === ""
            anchors.centerIn: parent
            text: field.hint
            color: config.muted
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.IBeamCursor
            onPressed: event => {
                input.forceActiveFocus()
                event.accepted = false
            }
        }
    }

    component Choice: Rectangle {
        id: choice

        property string text: ""
        signal used

        width: label.implicitWidth + 32
        height: 36
        radius: 8
        color: area.containsMouse ? config.field : "transparent"
        border.width: 2
        border.color: activeFocus ? config.accent : "transparent"
        activeFocusOnTab: visible
        Keys.onReturnPressed: used()
        Keys.onEnterPressed: used()
        Keys.onSpacePressed: used()

        Words {
            id: label
            anchors.centerIn: parent
            text: choice.text
            color: config.muted
            font.pixelSize: 14
        }

        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            onClicked: choice.used()
        }
    }

    // One form, on the main monitor. The others stay empty.
    Item {
        anchors.fill: parent
        visible: typeof primaryScreen === "undefined" || primaryScreen

        Column {
            anchors.centerIn: parent
            spacing: 12

            Words {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatTime(root.now, "HH:mm")
                font.pixelSize: 106
                font.weight: Font.Medium
            }

            Words {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatDate(root.now, "dddd d MMMM")
                color: config.muted
                font.pixelSize: 24
            }

            Item {
                width: 1
                height: 24
            }

            Field {
                id: user
                hint: "User"
                text: userModel.lastUser
                input.KeyNavigation.tab: password.input
            }

            Field {
                id: password
                hint: root.busy ? "Checking…" : "Password"
                input.echoMode: TextInput.Password
                enabled: !root.busy
            }

            Words {
                anchors.horizontalCenter: parent.horizontalCenter
                height: 24
                text: root.problem || (keyboard.capsLock ? "Caps Lock is on" : "")
                color: root.problem ? config.danger : config.muted
            }
        }

        Choice {
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            anchors.margins: 24
            visible: sessions.count > 1
            text: "Session: " + root.sessionName
            onUsed: root.session = (root.session + 1) % sessions.count
        }

        Row {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 24
            spacing: 8

            Choice {
                visible: sddm.canSuspend
                text: "Suspend"
                onUsed: sddm.suspend()
            }

            Choice {
                visible: sddm.canReboot
                text: "Restart"
                onUsed: sddm.reboot()
            }

            Choice {
                visible: sddm.canPowerOff
                text: "Shut down"
                onUsed: sddm.powerOff()
            }
        }
    }

    Component.onCompleted: (user.text === "" ? user.input : password.input).forceActiveFocus()
}
