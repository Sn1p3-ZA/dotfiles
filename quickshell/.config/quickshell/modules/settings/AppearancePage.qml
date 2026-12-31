import QtQuick

import qs.modules.theme
import qs.modules.ui
import qs.services

SettingsPage {
    title: "Appearance"
    description: "Also applies to Hyprland, Kitty, Wofi, GTK apps and the lock screen"
    canReset: true
    onReset: Config.reset("appearance")

    Group {
        title: "Theme"

        ThemePicker {
            width: parent.width
        }

        StyledText {
            width: parent.width
            wrapMode: Text.WordWrap
            text: "Each theme remembers the accent and wallpaper you last used with it"
            color: Styling.colors.textMuted
            font.pixelSize: Styling.fonts.small
        }
    }

    Group {
        title: "Colour"

        AccentPicker {
            width: parent.width
        }
    }

    Group {
        title: "Text"

        TextRow {
            label: "Font"
            value: Config.appearance.fontFamily
            check: text => Qt.fontFamilies().includes(text)
            onEdited: v => Config.set("appearance", "fontFamily", v)
        }

        SliderRow {
            label: "Text size"
            from: 0.75
            to: 1.5
            step: 0.05
            value: Config.appearance.fontScale
            show: v => Math.round(v * 100) + "%"
            onEdited: v => Config.set("appearance", "fontScale", Math.round(v * 100) / 100)
        }
    }

    Group {
        title: "Shape"

        SliderRow {
            label: "Rounded corners"
            from: 0
            to: 20
            step: 1
            value: Config.appearance.radius
            show: v => v + " px"
            onEdited: v => Config.set("appearance", "radius", v)
        }

        SliderRow {
            label: "Gaps"
            description: "Between windows, bar and screen edge"
            from: 0
            to: 40
            step: 2
            value: Config.appearance.gap
            show: v => v + " px"
            onEdited: v => Config.set("appearance", "gap", v)
        }

        ComboRow {
            label: "Animations"
            options: [{ label: "Off", value: 0 }, { label: "Slow", value: 0.5 }, { label: "Normal", value: 1 }, { label: "Fast", value: 2 }]
            value: Config.appearance.animationSpeed
            onEdited: v => Config.set("appearance", "animationSpeed", v)
        }
    }
}
