import QtQuick
import Quickshell.Services.Notifications
import Quickshell.Widgets

import qs.modules.state
import qs.modules.theme
import qs.modules.ui
import qs.services

// Used both in the list and as a popup
Rectangle {
    id: root

    required property var item
    property bool popup: false
    readonly property bool hovered: hover.hovered
    readonly property bool critical: item.urgency === NotificationUrgency.Critical
    readonly property string image: Notifications.imageOf(item) || Notifications.iconOf(item)
    readonly property var buttons: item.actions.filter(a => a.identifier !== "default" && a.text !== "")

    readonly property bool replying: Notifications.replying === item
    property bool snoozing: false // choosing for how long

    signal activated

    implicitHeight: Math.max(36, texts.implicitHeight) + Styling.spacing.panel * 2
    radius: popup ? Styling.radii.panel : Styling.radii.card
    color: popup ? Styling.colors.panelBackground : Styling.colors.surfaceCard
    border.width: popup || critical ? Styling.controls.borderWidth : 0
    border.color: critical ? Styling.colors.danger : Styling.colors.borderSubtle

    HoverHandler {
        id: hover
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        onClicked: mouse => {
            if (mouse.button === Qt.MiddleButton) {
                root.item.dismiss()
            } else if (!root.replying && !root.snoozing) {
                root.activated()
                Notifications.activate(root.item)
            }
        }
    }

    ClippingRectangle {
        id: picture
        x: Styling.spacing.panel
        y: Styling.spacing.panel
        width: 36
        height: 36
        radius: Styling.radii.small
        color: "transparent"

        IconHandler {
            anchors.centerIn: parent
            visible: root.image === ""
            iconName: "bell"
            iconColor: Styling.colors.textMuted
        }

        Image {
            anchors.fill: parent
            source: root.image
            sourceSize.width: 72
            sourceSize.height: 72
            fillMode: Image.PreserveAspectFit
        }
    }

    Column {
        id: texts
        anchors.left: picture.right
        anchors.leftMargin: Styling.spacing.panel
        anchors.right: parent.right
        anchors.rightMargin: Styling.spacing.panel
        y: Styling.spacing.panel
        spacing: 2

        Item {
            width: parent.width
            implicitHeight: 16

            StyledText {
                anchors.left: parent.left
                anchors.right: time.left
                anchors.rightMargin: Styling.spacing.section
                text: root.critical ? Notifications.appName(root.item) + ", urgent" : Notifications.appName(root.item)
                color: root.critical ? Styling.colors.danger : Styling.colors.textMuted
                font.pixelSize: Styling.fonts.small
                elide: Text.ElideRight
            }

            StyledText {
                id: time
                anchors.right: parent.right
                visible: !root.hovered
                text: Notifications.timeOf(root.item, Time.now)
                color: Styling.colors.textMuted
                font.pixelSize: Styling.fonts.small
            }

            IconButton {
                anchors.right: close.left
                anchors.rightMargin: Styling.spacing.tight
                anchors.verticalCenter: parent.verticalCenter
                visible: root.hovered
                width: 22
                height: 22
                iconName: "clock"
                toolTipText: "Snooze"
                iconWidth: 14
                iconHeight: 14
                onClicked: root.snoozing = !root.snoozing
            }

            IconButton {
                id: close
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                visible: root.hovered
                width: 22
                height: 22
                iconName: "x"
                iconWidth: 14
                iconHeight: 14
                onClicked: root.item.dismiss()
            }
        }

        StyledText {
            width: parent.width
            text: Notifications.plain(root.item.summary)
            font.pixelSize: Styling.fonts.subtitle
            font.bold: true
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
        }

        StyledText {
            width: parent.width
            visible: text !== ""
            text: Notifications.plain(root.item.body)
            color: Styling.colors.textSecondary
            wrapMode: Text.Wrap
            maximumLineCount: root.popup ? 4 : 6
            elide: Text.ElideRight
        }

        Flow {
            visible: !root.snoozing && !root.replying && (root.buttons.length > 0 || root.item.hasInlineReply)
            width: parent.width
            topPadding: Styling.spacing.tight
            spacing: Styling.spacing.section

            Button {
                visible: root.item.hasInlineReply
                size: "sm"
                text: "Reply"
                onClicked: Notifications.startReply(root.item)
            }

            Repeater {
                model: root.buttons

                Button {
                    required property var modelData
                    size: "sm"
                    text: modelData.text
                    onClicked: {
                        root.activated()
                        modelData.invoke()
                    }
                }
            }
        }

        Flow {
            visible: root.snoozing
            width: parent.width
            topPadding: Styling.spacing.tight
            spacing: Styling.spacing.section

            StyledText {
                height: Styling.controls.heightSmall
                verticalAlignment: Text.AlignVCenter
                text: "Snooze"
                color: Styling.colors.textMuted
            }

            Repeater {
                model: [["10 min", "in 10 min"], ["1 hour", "in 1 hour"], ["Tomorrow", "tomorrow 9:00"]]

                Button {
                    required property var modelData
                    size: "sm"
                    text: modelData[0]
                    onClicked: Notifications.snooze(root.item, Notes.parse(modelData[1]))
                }
            }
        }

        Loader {
            active: root.replying && !root.snoozing
            visible: active
            width: parent.width

            sourceComponent: Item {
                implicitHeight: field.height + Styling.spacing.section

                TextField {
                    id: field
                    anchors.left: parent.left
                    anchors.right: send.left
                    anchors.rightMargin: Styling.spacing.section
                    anchors.bottom: parent.bottom
                    placeholderText: root.item.inlineReplyPlaceholder || "Reply"
                    onTextChanged: Notifications.draft = text
                    onAccepted: Notifications.sendReply()
                    Keys.onEscapePressed: Notifications.stopReply()
                    Component.onCompleted: {
                        text = Notifications.draft
                        forceActiveFocus()
                    }
                }

                IconButton {
                    id: send
                    anchors.right: parent.right
                    anchors.verticalCenter: field.verticalCenter
                    enabled: field.text.trim() !== ""
                    iconName: "send"
                    onClicked: Notifications.sendReply()
                }
            }
        }
    }
}
