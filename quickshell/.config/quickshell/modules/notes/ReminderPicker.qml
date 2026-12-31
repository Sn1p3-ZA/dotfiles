import QtQuick

import qs.modules.theme
import qs.modules.ui
import qs.services

// Common moments, and a field for any other
Flow {
    id: root

    signal picked(double due)

    function focusField() {
        field.forceActiveFocus()
    }

    spacing: Styling.spacing.section

    Repeater {
        // Leaves out what has already passed today
        model: [["1 hour", "in 1 hour"], ["Tonight", "today 19:00"], ["Tomorrow", "tomorrow 9:00"], ["Next week", "next week"]].filter(c => Notes.parse(c[1]) > 0)

        Button {
            required property var modelData
            size: "sm"
            text: modelData[0]
            onClicked: root.picked(Notes.parse(modelData[1]))
        }
    }

    TextField {
        id: field
        width: 150
        height: Styling.controls.heightSmall
        placeholderText: "fri 14:00, in 20 min"
        onValueEdited: error = false
        onAccepted: {
            const due = Notes.parse(text)
            error = due === 0
            if (due > 0) {
                text = ""
                root.picked(due)
            }
        }
    }

    StyledText {
        readonly property double due: Notes.parse(field.text)
        height: Styling.controls.heightSmall
        verticalAlignment: Text.AlignVCenter
        visible: field.text !== ""
        text: due > 0 ? Notes.describe(due) : field.error ? "Not a time ahead" : ""
        color: due > 0 ? Styling.colors.textSecondary : Styling.colors.danger
    }
}
