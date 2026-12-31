import QtQuick

import qs.modules.state
import qs.modules.theme
import qs.modules.ui
import qs.services

// A note whose time has come. It stays until it is answered.
Rectangle {
    id: root

    required property string noteId
    readonly property var note: Notes.byId(noteId) || { text: "", due: 0 }

    implicitHeight: content.height + Styling.spacing.panel * 2
    radius: Styling.radii.panel
    color: Styling.colors.panelBackground
    border.width: Styling.controls.borderWidth
    border.color: Styling.colors.accent

    MouseArea {
        anchors.fill: parent
        onClicked: Panels.open("notes")
    }

    Column {
        id: content
        x: Styling.spacing.panel
        y: Styling.spacing.panel
        width: parent.width - x * 2
        spacing: Styling.spacing.section

        Row {
            spacing: Styling.spacing.section

            IconHandler {
                anchors.verticalCenter: parent.verticalCenter
                iconName: "bell-ring"
                iconWidth: 14
                iconHeight: 14
                iconColor: Styling.colors.accent
            }

            StyledText {
                text: "Reminder, " + Notes.describe(root.note.due)
                color: Styling.colors.textMuted
                font.pixelSize: Styling.fonts.small
            }
        }

        StyledText {
            width: parent.width
            text: root.note.text
            font.pixelSize: Styling.fonts.subtitle
            wrapMode: Text.Wrap
            maximumLineCount: 8
            elide: Text.ElideRight
        }

        Flow {
            width: parent.width
            topPadding: Styling.spacing.tight
            spacing: Styling.spacing.section

            Button {
                size: "sm"
                variant: "primary"
                text: "Done"
                onClicked: Notes.change(root.noteId, { due: 0 })
            }

            Repeater {
                model: [["10 min", "in 10 min"], ["1 hour", "in 1 hour"], ["Tomorrow", "tomorrow 9:00"]]

                Button {
                    required property var modelData
                    size: "sm"
                    text: modelData[0]
                    onClicked: Notes.change(root.noteId, { due: Notes.parse(modelData[1]) })
                }
            }

            Button {
                size: "sm"
                variant: "ghost"
                text: "Delete"
                onClicked: Notes.remove(root.noteId)
            }
        }
    }
}
