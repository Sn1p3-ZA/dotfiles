pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.services

// Night light and staying awake
Singleton {
    id: root

    // Stops dimming, locking and screen-off. The bar holds the actual inhibitor,
    // because Wayland ties it to a window.
    property bool stayAwake: false

    // hyprsunset switches by itself at the times in hyprsunset.conf. Switching here
    // lasts until the next of those times.
    property bool nightLight: false
    readonly property int nightTemperature: Math.max(1500, Math.min(6000, Config.focus.nightTemperature))

    function refresh() {
        reader.running = true
    }

    function setNightLight(on) {
        nightLight = on
        Quickshell.execDetached(["hyprctl", "hyprsunset"].concat(on ? ["temperature", String(nightTemperature)] : ["identity"]))
    }

    Process {
        id: reader
        command: ["hyprctl", "hyprsunset", "temperature"]
        stdout: StdioCollector {
            onStreamFinished: root.nightLight = Number(text) > 0 && Number(text) < 6000
        }
    }

    Component.onCompleted: refresh()
}
