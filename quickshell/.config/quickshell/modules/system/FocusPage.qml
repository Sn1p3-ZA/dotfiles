import QtQuick

import qs.modules.theme
import qs.modules.ui
import qs.services

Column {
    id: root

    spacing: Styling.spacing.tight

    PageHeader {
        title: "Focus"
        settingsPage: "focus"
    }

    Repeater {
        model: [""].concat(Focus.names)

        ChoiceRow {
            required property string modelData
            text: Focus.titleOf(modelData)
            iconName: Focus.icons[modelData] || "circle"
            chosen: Focus.active === modelData
            detail: modelData === "" ? "" : root.summary(Focus.rulesOf(modelData))
            onClicked: Focus.setMode(modelData)
        }
    }

    function summary(rules) {
        return [rules.quiet && "quiet", rules.stayAwake && "stays awake", rules.nightLight && "warm", rules.calm && "no effects", rules.noGaps && "no gaps"].filter(r => r).join(", ")
    }
}
