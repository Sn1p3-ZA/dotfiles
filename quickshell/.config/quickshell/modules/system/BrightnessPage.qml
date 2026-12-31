import QtQuick

import qs.modules.theme
import qs.modules.ui
import qs.services

Column {
    id: root

    spacing: Styling.spacing.workspace

    PageHeader {
        title: "Brightness"
        settingsPage: "displays"
    }

    Repeater {
        model: Brightness.names

        Column {
            id: entry

            required property string modelData

            width: root.width

            StyledText {
                text: entry.modelData
                color: Styling.colors.textMuted
            }

            BrightnessRow {
                level: Brightness.of(entry.modelData)
                onEdited: v => Brightness.set(entry.modelData, v)
            }
        }
    }
}
