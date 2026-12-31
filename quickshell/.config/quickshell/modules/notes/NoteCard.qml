import QtQuick

import qs.modules.theme
import qs.modules.ui
import qs.services

// One note. Click the text to change it; there is nothing to save.
Rectangle {
    id: root

    required property string noteId
    readonly property var note: Notes.byId(noteId) || { text: "", pinned: false, due: 0 }
    readonly property bool ringing: Notes.ringing.some(n => n.id === noteId)
    property bool picking: false

    height: content.height + Styling.spacing.workspace * 2
    radius: Styling.radii.card
    color: Styling.colors.surfaceCard
    border.width: ringing || body.activeFocus ? Styling.controls.borderWidth : 0
    border.color: ringing ? Styling.colors.accent : Styling.colors.borderStrong

    Column {
        id: content
        x: Styling.spacing.workspace
        y: Styling.spacing.workspace
        width: parent.width - x * 2
        spacing: Styling.spacing.tight

        TextArea {
            id: body
            width: parent.width
            implicitHeight: contentHeight + topPadding + bottomPadding
            leftPadding: Styling.spacing.tight
            wrapMode: TextEdit.Wrap
            textFormat: TextEdit.PlainText
            font.pixelSize: Styling.fonts.subtitle
            background: null
            Component.onCompleted: text = root.note.text
            onValueEdited: value => Notes.edit(root.noteId, value)
            // Tab moves on, as everywhere else
            Keys.onTabPressed: nextItemInFocusChain().forceActiveFocus()
            Keys.onBacktabPressed: nextItemInFocusChain(false).forceActiveFocus()
        }

        Item {
            width: parent.width
            height: Styling.controls.heightSmall

            Button {
                visible: root.note.due > 0
                size: "sm"
                variant: root.ringing ? "primary" : "secondary"
                text: root.ringing ? "Done" : Notes.describe(root.note.due)
                onClicked: root.ringing ? Notes.change(root.noteId, { due: 0 }) : root.picking = !root.picking
            }

            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter

                IconButton {
                    iconName: "bell"
                    iconWidth: 16
                    iconHeight: 16
                    iconColor: root.picking ? Styling.colors.accent : Styling.colors.textSecondary
                    toolTipText: "Remind me"
                    onClicked: root.picking = !root.picking
                }

                IconButton {
                    iconName: root.note.pinned ? "pin-off" : "pin"
                    iconWidth: 16
                    iconHeight: 16
                    iconColor: root.note.pinned ? Styling.colors.accent : Styling.colors.textSecondary
                    toolTipText: root.note.pinned ? "Unpin" : "Keep at the top"
                    onClicked: Notes.change(root.noteId, { pinned: !root.note.pinned })
                }

                IconButton {
                    iconName: "trash"
                    iconWidth: 16
                    iconHeight: 16
                    iconColor: Styling.colors.textSecondary
                    toolTipText: "Delete"
                    onClicked: Notes.remove(root.noteId)
                }
            }
        }

        ReminderPicker {
            visible: root.picking
            width: parent.width
            onVisibleChanged: if (visible) focusField()
            onPicked: due => {
                Notes.change(root.noteId, { due: due })
                root.picking = false
            }
        }

        Button {
            visible: root.picking && root.note.due > 0
            size: "sm"
            variant: "ghost"
            text: "Remove the reminder"
            onClicked: {
                Notes.change(root.noteId, { due: 0 })
                root.picking = false
            }
        }
    }
}
