pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Installed Steam games, last played first
Singleton {
    id: root

    property var all: [] // [{ id, name, minutes, last }]

    function refresh() {
        reader.running = true
    }

    function played(game) {
        if (game.minutes < 1) {
            return ""
        }
        return game.minutes < 60 ? game.minutes + " min" : Math.floor(game.minutes / 60).toLocaleString(Qt.locale("en_US"), "f", 0) + " h"
    }

    function start(game) {
        Quickshell.execDetached(["steam", "steam://rungameid/" + game.id])
    }

    Process {
        id: reader
        command: [Quickshell.shellPath("scripts/steam-games.py")]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.all = JSON.parse(text)
                } catch (error) {
                    root.all = []
                }
            }
        }
    }
}
