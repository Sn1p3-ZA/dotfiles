import QtQuick

import qs.modules.shell
import qs.modules.state
import qs.modules.theme
import qs.modules.ui
import qs.services

// A tall panel on the right
PanelSurface {
    name: "chat"
    side: "right"
    panelWidth: 480
    fillHeight: true

    content: Item {
        id: root

        Item {
            id: header
            width: parent.width
            height: Styling.controls.height

            StyledText {
                x: Styling.spacing.tight
                anchors.verticalCenter: parent.verticalCenter
                text: "Chat"
                font.pixelSize: Styling.fonts.bar
                font.bold: true
            }

            ComboBox {
                x: 56
                width: 220
                enabled: !Chat.busy
                model: Chat.choices
                textRole: "label"
                currentIndex: Chat.choices.findIndex(c => c.value === Chat.choice)
                onActivated: index => Chat.choose(Chat.choices[index].value)
            }

            Row {
                anchors.right: parent.right

                IconButton {
                    visible: Chat.messages.length > 0
                    iconName: "plus"
                    toolTipText: "New chat"
                    onClicked: Chat.clear()
                }

                IconButton {
                    iconName: "settings"
                    iconWidth: 16
                    iconHeight: 16
                    toolTipText: "Settings"
                    onClicked: Panels.openSettings("services")
                }
            }
        }

        Column {
            visible: !Chat.ready
            anchors.centerIn: parent
            width: parent.width - 80
            spacing: Styling.spacing.panelInner

            StyledText {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: "This needs an address and a model. Anything that speaks the OpenAI chat format works, online or on this computer."
                color: Styling.colors.textSecondary
                font.pixelSize: Styling.fonts.subtitle
            }

            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                variant: "primary"
                text: "Set it up"
                onClicked: Panels.openSettings("services")
            }
        }

        ListView {
            id: list

            property bool follow: true

            visible: Chat.ready
            anchors.top: header.bottom
            anchors.topMargin: Styling.spacing.panel
            anchors.bottom: composer.top
            anchors.bottomMargin: Styling.spacing.panel
            width: parent.width
            clip: true
            spacing: Styling.spacing.panel
            boundsBehavior: Flickable.StopAtBounds
            model: Chat.messages.length + (Chat.busy ? 1 : 0)

            // Stay at the end while an answer grows, unless scrolled up
            onMovementEnded: follow = atYEnd
            onContentHeightChanged: if (follow) positionViewAtEnd()
            Component.onCompleted: positionViewAtEnd()

            delegate: ChatMessage {
                required property int index
                width: list.width
                message: Chat.messages[index] || { role: "assistant", text: Chat.answer || "…", image: "" }
            }
        }

        ChatComposer {
            id: composer
            visible: Chat.ready
            anchors.bottom: parent.bottom
            width: parent.width
            onSent: list.follow = true
        }
    }
}
