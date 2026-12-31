pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.modules.state
import qs.services

// An equaliser for everything that plays, run by PipeWire itself. "Flat" runs nothing.
Singleton {
    id: root

    readonly property var all: [
        { key: "flat", name: "Flat" },
        { key: "bass", name: "More bass" },
        { key: "voice", name: "Clear voices" }
    ]
    readonly property string current: all.some(p => p.key === Config.sound.preset) ? Config.sound.preset : "flat"

    function choose(key) {
        Config.set("sound", "preset", key)
    }

    onCurrentChanged: filter.start()
    Component.onCompleted: filter.start()

    Process {
        id: filter

        property string playing: ""
        property int failures: 0

        // Stops first when something else is playing; onExited then starts the new one
        function start() {
            failures = 0
            if (running) {
                running = playing === root.current
            } else {
                launch()
            }
        }

        function launch() {
            if (root.current !== "flat") {
                playing = root.current
                command = [Quickshell.shellPath("scripts/sound-preset.sh"), root.current]
                running = true
            }
        }

        onExited: {
            if (playing !== root.current) {
                launch()
            } else if (root.current !== "flat") {
                failures += 1 // PipeWire may be restarting
                if (failures < 5) {
                    again.start()
                } else {
                    Panels.say("volume-x", "The sound preset stopped working")
                }
            }
        }
    }

    Timer {
        id: again
        interval: 3000
        onTriggered: {
            if (!filter.running) {
                filter.launch()
            }
        }
    }
}
