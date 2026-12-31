import QtQuick

import qs.modules.theme
import qs.modules.ui
import qs.services

SettingsPage {
    id: root

    title: "Weather and AI"
    description: "The town and the key are kept in local.json, which is never put in git"

    Group {
        title: "Weather"

        TextRow {
            label: "Town"
            description: Local.hasPlace ? `Showing ${Local.place.name}` : "Type a town and press Enter, then pick it below"
            placeholder: "Search for a town"
            onEdited: name => Weather.search(name)
        }

        Repeater {
            model: Weather.places

            MenuItem {
                required property var modelData
                iconName: "map-pin"
                text: modelData.label
                onClicked: Weather.choose(modelData)
            }
        }

        StyledText {
            visible: Weather.searchProblem !== ""
            text: Weather.searchProblem
            color: Styling.colors.warning
        }

        ComboRow {
            label: "Units"
            options: [{ label: "Celsius", value: false }, { label: "Fahrenheit", value: true }]
            value: Config.weather.fahrenheit
            onEdited: v => Config.set("weather", "fahrenheit", v)
        }

        StyledText {
            width: parent.width
            wrapMode: Text.WordWrap
            text: "The forecast comes from open-meteo.com, which receives this location and nothing else."
            color: Styling.colors.textMuted
        }
    }

    Group {
        title: "Second clock"

        TextRow {
            label: "Time zone"
            description: "Shown under the calendar. Leave empty for none."
            placeholder: "Europe/Amsterdam"
            value: Config.calendar.secondZone
            check: t => /^([\w+-]+(\/[\w+-]+)*)?$/.test(t)
            onEdited: v => Config.set("calendar", "secondZone", v)
        }
    }

    Group {
        title: "Countdowns"

        ToggleRow {
            label: "Count down the days"
            description: "Add them under the calendar. The morning summary shows them too."
            value: Config.calendar.countdowns
            onEdited: on => Config.set("calendar", "countdowns", on)
        }
    }

    Group {
        title: "AI chat"

        ComboRow {
            label: "Service"
            description: Chat.usesClaude ? "Uses the account Claude Code is signed in to, and counts towards its limits" : "Any service that speaks the OpenAI chat format"
            controlWidth: 280
            options: Chat.choices
            value: Chat.choice
            onEdited: v => Chat.choose(v)
        }

        TextRow {
            visible: !Chat.usesClaude
            label: "Address"
            controlWidth: 280
            placeholder: "https://api.x.ai/v1"
            value: Config.ai.url
            check: t => t === "" || /^https?:\/\/\S+$/.test(t)
            onEdited: v => Config.set("ai", "url", v.replace(/\/+$/, ""))
        }

        TextRow {
            visible: !Chat.usesClaude
            label: "Model"
            controlWidth: 280
            value: Config.ai.model
            onEdited: v => Config.set("ai", "model", v)
        }

        TextRow {
            visible: !Chat.usesClaude
            label: "Key"
            description: Local.aiKey !== "" ? "A key is saved" : "Not needed for a service on this computer"
            controlWidth: 280
            secret: true
            value: Local.aiKey
            onEdited: v => Local.setAiKey(v)
        }

        StyledText {
            text: "Instructions"
        }

        TextArea {
            width: parent.width
            text: Config.ai.prompt
            onEditingFinished: Config.set("ai", "prompt", text.trim())
        }
    }
}
