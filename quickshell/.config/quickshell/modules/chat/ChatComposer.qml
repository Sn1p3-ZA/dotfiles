import QtQuick

import qs.modules.theme
import qs.modules.ui
import qs.services

// Error line, attachments, text field and send button
Column {
    id: root

    signal sent

    // Typing goes on after a click on one of the buttons
    Connections {
        target: Chat

        function onAttachedTextChanged() {
            input.forceActiveFocus()
        }

        function onAttachedImageChanged() {
            input.forceActiveFocus()
        }
    }

    spacing: Styling.spacing.section

    function act() {
        if (Chat.busy) {
            Chat.stop()
        } else {
            sent()
            Chat.send(input.text)
            input.text = ""
        }
    }

    Row {
        visible: Chat.problem !== ""
        width: parent.width
        spacing: Styling.spacing.workspace

        StyledText {
            width: parent.width - again.width - parent.spacing
            wrapMode: Text.WordWrap
            text: Chat.problem
            color: Styling.colors.danger
        }

        Button {
            id: again
            size: "sm"
            text: "Try again"
            onClicked: Chat.retry()
        }
    }

    Flow {
        width: parent.width
        spacing: Styling.spacing.section

        Button {
            size: "sm"
            variant: Chat.attachedText !== "" ? "primary" : "secondary"
            text: Chat.attachedText !== "" ? `Remove clipboard (${Chat.attachedText.length} letters)` : "Add clipboard"
            onClicked: Chat.attachedText !== "" ? Chat.attachedText = "" : Chat.attachClipboard()
        }

        Button {
            size: "sm"
            variant: Chat.attachedImage !== "" ? "primary" : "secondary"
            text: Chat.attachedImage !== "" ? "Remove picture" : "Add part of the screen"
            onClicked: Chat.attachedImage !== "" ? Chat.attachedImage = "" : Chat.attachPicture()
        }
    }

    Item {
        width: parent.width
        height: Math.min(180, input.implicitHeight)

        Flickable {
            anchors.left: parent.left
            anchors.right: button.left
            anchors.rightMargin: Styling.spacing.section
            height: parent.height
            contentHeight: input.implicitHeight
            contentY: Math.max(0, contentHeight - height)
            clip: true

            TextArea {
                id: input
                width: parent.width
                wrapMode: TextEdit.Wrap
                placeholderText: "Ask something. Shift+Enter for a new line."
                Component.onCompleted: forceActiveFocus()
                Keys.onReturnPressed: event => {
                    if (event.modifiers & Qt.ShiftModifier) {
                        event.accepted = false
                    } else {
                        root.act()
                    }
                }
            }
        }

        IconButton {
            id: button
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            iconName: Chat.busy ? "circle-stop" : "send"
            toolTipText: Chat.busy ? "Stop" : "Send"
            onClicked: root.act()
        }
    }
}
