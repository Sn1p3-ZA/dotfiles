pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Brightness of external monitors, through ddcutil. Monitors answer slowly, so
// only the newest value for each one is sent.
Singleton {
    id: root

    property var buses: ({})   // monitor name to I2C bus number
    property var levels: ({})  // monitor name to percent
    property var waiting: ({}) // values still to be sent

    readonly property var names: Object.keys(levels).sort()
    readonly property bool available: names.length > 0
    readonly property int average: available ? Math.round(names.reduce((sum, n) => sum + levels[n], 0) / names.length) : 0

    signal changedByKey

    function has(name) {
        return levels[name] !== undefined
    }

    function of(name) {
        return levels[name] || 0
    }

    function set(name, percent) {
        if (!has(name)) {
            return
        }
        const value = Math.max(0, Math.min(100, Math.round(percent)))
        levels = Object.assign({}, levels, { [name]: value })
        waiting[name] = value
        sendNext()
    }

    function setAll(percent) {
        names.forEach(n => set(n, percent))
    }

    function step(by) {
        names.forEach(n => set(n, of(n) + by))
        changedByKey()
    }

    function sendNext() {
        const name = Object.keys(waiting)[0]
        if (name === undefined || writer.running) {
            return
        }
        const value = waiting[name]
        delete waiting[name]
        writer.command = ["ddcutil", "--bus", String(buses[name]), "--noverify", "setvcp", "10", String(value)]
        writer.running = true
    }

    Process {
        id: writer
        onExited: root.sendNext()
    }

    // Finding the monitors takes a few seconds, so it waits until login has settled
    Timer {
        interval: 4000
        running: true
        onTriggered: finder.running = true
    }

    Process {
        id: finder
        command: ["sh", "-c", `
            command -v ddcutil >/dev/null || exit 0
            ddcutil detect --brief 2>/dev/null | awk '/I2C bus:/{sub(".*i2c-", ""); bus=$0} /DRM connector:/{sub(/.*card[0-9]+-/, ""); print bus, $0}' |
            while read -r bus name; do
                echo "$name $bus $(ddcutil --bus "$bus" --brief getvcp 10 2>/dev/null)"
            done`]
        stdout: StdioCollector {
            onStreamFinished: {
                const buses = {}
                const levels = {}
                for (const line of text.split("\n")) {
                    // DP-1 9 VCP 10 C 70 100
                    const match = /^(\S+) (\d+) VCP 10 C (\d+) (\d+)/.exec(line)
                    if (match) {
                        buses[match[1]] = Number(match[2])
                        levels[match[1]] = Math.round(Number(match[3]) / Number(match[4]) * 100)
                    }
                }
                root.buses = buses
                root.levels = levels
            }
        }
    }
}
