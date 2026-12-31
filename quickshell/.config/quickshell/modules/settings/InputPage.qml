import QtQuick

import qs.modules.theme
import qs.modules.ui
import qs.services

SettingsPage {
    title: "Input"
    canReset: true
    onReset: Config.reset("input")

    Group {
        title: "Keyboard"

        TextRow {
            label: "Layout"
            description: "Such as us, gb, de or us,za for two"
            value: Config.input.layout
            check: t => /^[a-z]{2,}(,[a-z]{2,})*$/.test(t)
            onEdited: v => Config.set("input", "layout", v)
        }

        SliderRow {
            label: "Repeat speed"
            from: 10
            to: 60
            step: 5
            value: Config.input.repeatRate
            show: v => v + " / s"
            onEdited: v => Config.set("input", "repeatRate", v)
        }

        SliderRow {
            label: "Wait before repeating"
            from: 200
            to: 1000
            step: 50
            value: Config.input.repeatDelay
            show: v => v + " ms"
            onEdited: v => Config.set("input", "repeatDelay", v)
        }
    }

    Group {
        title: "Mouse"

        SliderRow {
            label: "Speed"
            from: -1
            to: 1
            step: 0.1
            value: Config.input.sensitivity
            show: v => (v > 0 ? "+" : "") + v.toFixed(1)
            onEdited: v => Config.set("input", "sensitivity", Math.round(v * 10) / 10)
        }
    }
}
