import QtQuick

import qs.modules.system
import qs.modules.theme
import qs.modules.ui
import qs.services

SettingsPage {
    title: "Sound"
    canReset: true
    onReset: Config.reset("sound")

    Group {
        SoundPage {
            width: parent.width
        }
    }

    Group {
        SliderRow {
            label: "Volume limit"
            description: "Above 100% may distort"
            from: 50
            to: 150
            step: 5
            value: Config.sound.limit
            show: v => v + "%"
            onEdited: v => Config.set("sound", "limit", v)
        }
    }

    Group {
        title: "Devices to list"

        ToggleList {
            items: Audio.devices.map(n => ({ label: Audio.nameOf(n) + (n.isSink ? "" : " (microphone)"), value: n.name }))
            chosen: items.map(i => i.value).filter(v => !Audio.hidden.includes(v))
            onEdited: shown => Config.set("sound", "hidden", items.map(i => i.value).filter(v => !shown.includes(v)))
        }
    }
}
