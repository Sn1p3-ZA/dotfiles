import QtQuick

import qs.modules.theme
import qs.modules.ui
import qs.services

SettingsPage {
    title: "Focus and bedtime"
    canReset: true
    onReset: Config.reset("focus")

    Group {
        title: "Night light"

        ToggleRow {
            label: "Warm the screen every evening"
            value: Config.focus.nightLight
            onEdited: on => Config.set("focus", "nightLight", on)
        }

        TextRow {
            label: "From"
            controlWidth: 90
            enabled: Config.focus.nightLight
            value: Config.focus.nightFrom
            check: t => Config.minutesOf(t) >= 0
            onEdited: v => Config.set("focus", "nightFrom", v)
        }

        TextRow {
            label: "Until"
            controlWidth: 90
            enabled: Config.focus.nightLight
            value: Config.focus.nightTo
            check: t => Config.minutesOf(t) >= 0
            onEdited: v => Config.set("focus", "nightTo", v)
        }

        SliderRow {
            label: "Warmth"
            description: "Further left is warmer"
            from: 2500
            to: 6000
            step: 100
            value: Config.focus.nightTemperature
            show: v => v + " K"
            onEdited: v => Config.set("focus", "nightTemperature", v)
        }
    }

    Group {
        title: "Bedtime"

        ToggleRow {
            label: "Remind me to stop"
            description: "Warms the screen, then shows one alert that you can snooze"
            value: Config.focus.bedtime
            onEdited: on => Config.set("focus", "bedtime", on)
        }

        TextRow {
            label: "At"
            controlWidth: 90
            enabled: Config.focus.bedtime
            value: Config.focus.bedtimeAt
            check: t => Config.minutesOf(t) >= 0
            onEdited: v => Config.set("focus", "bedtimeAt", v)
        }

        SliderRow {
            label: "Snooze for"
            from: 5
            to: 60
            step: 5
            value: Config.focus.snoozeMinutes
            show: v => v + " min"
            onEdited: v => Config.set("focus", "snoozeMinutes", v)
        }
    }

    Group {
        title: "Morning summary"

        ToggleRow {
            label: "Show it every morning"
            description: "Weather, reminders, prices and the main news, the first time you use the computer"
            value: Config.focus.morning
            onEdited: on => Config.set("focus", "morning", on)
        }

        TextRow {
            label: "Not before"
            controlWidth: 90
            enabled: Config.focus.morning
            value: Config.focus.morningFrom
            check: t => Config.minutesOf(t) >= 0
            onEdited: v => Config.set("focus", "morningFrom", v)
        }

        ToggleRow {
            label: "Let Claude pick the main news"
            description: Chat.usesClaude ? "It gets the headlines and nothing else" : "Needs Claude as the service of the AI chat"
            value: Config.focus.morningAi
            onEdited: on => Config.set("focus", "morningAi", on)
        }
    }

    Group {
        title: "Instant replay"

        ComboRow {
            label: "Keep the last moments ready to save"
            description: "In memory only, until you save them"
            options: [{ label: "While a game is open", value: "games" }, { label: "Always", value: "always" }, { label: "Never", value: "off" }]
            value: Config.capture.replay
            onEdited: v => Config.set("capture", "replay", v)
        }

        ComboRow {
            label: "How much"
            description: "Applies the next time it starts"
            options: [{ label: "15 seconds", value: 15 }, { label: "30 seconds", value: 30 }, { label: "Minute", value: 60 }, { label: "2 minutes", value: 120 }]
            value: Config.capture.replaySeconds
            onEdited: v => Config.set("capture", "replaySeconds", v)
        }
    }

    Repeater {
        model: Focus.names

        Group {
            id: mode

            required property string modelData
            readonly property var rules: Focus.rulesOf(modelData)

            title: Focus.titleOf(modelData) + " mode"

            ToggleRow {
                visible: mode.modelData === "gaming"
                label: "Turn on when a game starts"
                description: "Games from Steam, and off again when the last one closes"
                value: Config.focus.autoGaming
                onEdited: on => Config.set("focus", "autoGaming", on)
            }

            Repeater {
                model: [
                    { key: "quiet", label: "Do Not Disturb" },
                    { key: "stayAwake", label: "Keep the screen on" },
                    { key: "nightLight", label: "Night light" },
                    { key: "calm", label: "Turn off window effects", description: "Animations, blur and shadows, which frees up the graphics card" },
                    { key: "noGaps", label: "No gaps or rounded corners" },
                    { key: "tearing", label: "Let games tear", description: "Less delay in fullscreen games, but the picture can split for a moment" }
                ]

                ToggleRow {
                    required property var modelData
                    label: modelData.label
                    description: modelData.description || ""
                    value: !!mode.rules[modelData.key]
                    onEdited: on => Focus.setRule(mode.modelData, modelData.key, on)
                }
            }
        }
    }
}
