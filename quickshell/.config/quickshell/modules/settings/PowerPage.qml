import QtQuick

import qs.modules.theme
import qs.modules.ui
import qs.services

SettingsPage {
    id: root

    title: "Power and idle"
    description: "Counted from the last time you touched the mouse or keyboard"
    canReset: true
    onReset: Config.reset("power")

    readonly property var steps: [0, 1, 2, 3, 5, 10, 12, 15, 20, 30, 45, 60, 120]

    Group {
        Repeater {
            model: [
                { key: "dim", label: "Dim the screen" },
                { key: "lock", label: "Lock" },
                { key: "screenOff", label: "Turn the screen off" },
                { key: "suspend", label: "Suspend" }
            ]

            ComboRow {
                required property var modelData
                readonly property int now: Config.power[modelData.key]
                label: modelData.label
                options: root.steps.concat(root.steps.includes(now) ? [] : [now]).sort((a, b) => a - b).map(m => ({ label: m === 0 ? "Never" : m === 1 ? "After 1 minute" : `After ${m} minutes`, value: m }))
                value: now
                onEdited: v => Config.set("power", modelData.key, v)
            }
        }

        StyledText {
            visible: Config.power.lock === 0
            width: parent.width
            wrapMode: Text.WordWrap
            text: "Without a lock time, anyone can use the computer when you walk away."
            color: Styling.colors.warning
        }
    }
}
