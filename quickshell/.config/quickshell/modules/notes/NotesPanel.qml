import QtQuick
import Quickshell

import qs.modules.shell
import qs.modules.state
import qs.modules.theme
import qs.modules.ui
import qs.services

// A tall panel on the right: write a note at the top, find the others below
PanelSurface {
    name: "notes"
    side: "right"
    panelWidth: 480
    fillHeight: true

    content: Item {
        id: root

        Component.onCompleted: Notes.removed = null

        function add() {
            if (Notes.add(input.text, Notes.draftDue)) {
                Notes.draft = ""
                Notes.draftDue = 0
                input.text = ""
                search.text = ""
                input.forceActiveFocus()
                list.positionViewAtBeginning()
            }
        }

        Column {
            id: head
            width: parent.width
            spacing: Styling.spacing.section

            Item {
                width: parent.width
                height: Styling.controls.height

                StyledText {
                    x: Styling.spacing.tight
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Notes"
                    font.pixelSize: Styling.fonts.bar
                    font.bold: true
                }

                TextField {
                    id: search
                    anchors.right: parent.right
                    width: 220
                    placeholderText: "Search"
                }
            }

            StyledText {
                visible: Notes.problem !== ""
                width: parent.width
                wrapMode: Text.Wrap
                text: Notes.problem
                color: Styling.colors.danger
            }

            TextArea {
                id: input
                width: parent.width
                wrapMode: TextEdit.Wrap
                textFormat: TextEdit.PlainText
                font.pixelSize: Styling.fonts.subtitle
                placeholderText: "Write a note. Enter keeps it, Shift+Enter starts a new line."
                Component.onCompleted: {
                    text = Notes.draft
                    cursorPosition = length
                    forceActiveFocus()
                }
                onValueEdited: value => Notes.draft = value
                Keys.onReturnPressed: event => {
                    if (event.modifiers & Qt.ShiftModifier) {
                        event.accepted = false
                    } else {
                        root.add()
                    }
                }
                Keys.onTabPressed: picker.visible ? picker.focusField() : search.forceActiveFocus()
            }

            ReminderPicker {
                id: picker
                visible: input.text.trim() !== "" && Notes.draftDue === 0
                width: parent.width
                onPicked: due => {
                    Notes.draftDue = due
                    input.forceActiveFocus()
                }
            }

            Row {
                visible: input.text.trim() !== ""
                spacing: Styling.spacing.section

                Button {
                    size: "sm"
                    variant: "primary"
                    text: Notes.draftDue > 0 ? "Keep and remind me" : "Keep"
                    onClicked: root.add()
                }

                Button {
                    visible: Notes.draftDue > 0
                    size: "sm"
                    text: Notes.describe(Notes.draftDue) + "  ×"
                    onClicked: Notes.draftDue = 0
                }
            }
        }

        StyledText {
            visible: list.count === 0
            anchors.centerIn: list
            text: Notes.list.length === 0 ? "Nothing here yet" : "No note has these words"
            color: Styling.colors.textMuted
            font.pixelSize: Styling.fonts.subtitle
        }

        ListView {
            id: list
            anchors.top: head.bottom
            anchors.topMargin: Styling.spacing.panel
            anchors.bottom: undo.visible ? undo.top : parent.bottom
            anchors.bottomMargin: undo.visible ? Styling.spacing.panel : 0
            width: parent.width
            clip: true
            spacing: Styling.spacing.section
            boundsBehavior: Flickable.StopAtBounds
            // Compares ids, so a card stays in place while its text changes
            model: ScriptModel {
                values: Notes.find(search.text)
            }

            delegate: NoteCard {
                required property string modelData
                width: list.width
                noteId: modelData
            }
        }

        Item {
            id: undo
            visible: Notes.removed !== null
            anchors.bottom: parent.bottom
            width: parent.width
            height: Styling.controls.height

            StyledText {
                x: Styling.spacing.tight
                anchors.verticalCenter: parent.verticalCenter
                text: "Note deleted"
                color: Styling.colors.textSecondary
            }

            Button {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                size: "sm"
                text: "Undo"
                onClicked: Notes.undo()
            }
        }
    }
}
