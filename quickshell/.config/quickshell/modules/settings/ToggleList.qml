import QtQuick

import qs.modules.theme
import qs.modules.ui

// One switch per item. items: [{ label, value }]; chosen: the values that are on.
Column {
    id: root

    property var items: []
    property var chosen: []
    property string empty: "Nothing here"

    signal edited(var chosen)

    width: parent ? parent.width : 0
    spacing: Styling.spacing.section

    StyledText {
        visible: root.items.length === 0
        text: root.empty
        color: Styling.colors.textMuted
    }

    Repeater {
        model: root.items

        ToggleRow {
            required property var modelData
            label: modelData.label
            value: root.chosen.includes(modelData.value)
            onEdited: on => root.edited(on ? root.chosen.concat([modelData.value]) : root.chosen.filter(v => v !== modelData.value))
        }
    }
}
