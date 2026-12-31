pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.services

// Monitor modes and positions. A change is tried first and undone after 15 seconds
// unless it is confirmed.
Singleton {
    id: root

    property var monitors: []  // from "hyprctl monitors"
    property var draft: ({})   // name to { mode, x, y, scale, vrr }
    property var before: null  // what to go back to while trying
    property int secondsLeft: 0

    readonly property bool trying: before !== null
    readonly property bool changed: JSON.stringify(draft) !== JSON.stringify(current())

    function refresh() {
        reader.running = true
    }

    function modeOf(m) {
        return `${m.width}x${m.height}@${Math.round(m.refreshRate)}`
    }

    // Modes as "2560x1440@200", best first and without near duplicates
    function modesOf(m) {
        const seen = m.availableModes.map(mode => mode.replace(/@([\d.]+)Hz$/, (all, hz) => "@" + Math.round(Number(hz))))
        const area = mode => Number(mode.split("x")[0]) * Number(mode.split("x")[1].split("@")[0])
        const rate = mode => Number(mode.split("@")[1])
        return seen.filter((mode, i) => seen.indexOf(mode) === i).sort((a, b) => area(b) - area(a) || rate(b) - rate(a))
    }

    function current(list) {
        const all = {}
        for (const m of list || monitors) {
            const saved = (Config.monitors.layout || {})[m.name]
            all[m.name] = { mode: modeOf(m), x: m.x, y: m.y, scale: m.scale, vrr: saved ? !!saved.vrr : m.vrr }
        }
        return all
    }

    function edit(name, key, value) {
        const next = JSON.parse(JSON.stringify(draft))
        next[name][key] = value
        draft = next
    }

    // Lua for Hyprland. Values are checked, because settings.json can be edited by hand.
    function luaFor(layout) {
        const lines = []
        for (const name of Object.keys(layout || {})) {
            const m = layout[name]
            if (!/^[\w.-]+$/.test(name) || !/^\d+x\d+@\d+$/.test(m.mode) || !(m.scale >= 0.5 && m.scale <= 4)) {
                continue
            }
            lines.push(`hl.monitor({ output = "${name}", mode = "${m.mode}", position = "${Math.round(m.x)}x${Math.round(m.y)}", scale = ${Number(m.scale)}, vrr = ${m.vrr ? 1 : 0} })`)
        }
        return lines.join("\n")
    }

    function send(layout) {
        Quickshell.execDetached(["hyprctl", "eval", luaFor(layout)])
        later.restart()
    }

    function attempt() {
        before = current()
        secondsLeft = 15
        send(draft)
    }

    function keep() {
        before = null
        Config.set("monitors", "layout", JSON.parse(JSON.stringify(draft)))
    }

    function undo() {
        const old = before
        before = null
        draft = old
        send(old)
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.trying
        onTriggered: {
            root.secondsLeft -= 1
            if (root.secondsLeft <= 0) {
                root.undo()
            }
        }
    }

    Timer {
        id: later
        interval: 800
        onTriggered: root.refresh()
    }

    Process {
        id: reader
        command: ["hyprctl", "monitors", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                // The draft first, because the page looks up every monitor in it
                const found = JSON.parse(text).sort((a, b) => a.x - b.x)
                if (!root.trying) {
                    root.draft = root.current(found)
                }
                root.monitors = found
            }
        }
    }
}
