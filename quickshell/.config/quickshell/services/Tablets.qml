pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

import qs.modules.state
import qs.services

// Drawing tablets. Hyprland does the work; this knows which are connected, and turns
// the choices in Config.tablet into its settings. Sizes are in millimetres.
Singleton {
    id: root

    property var connected: [] // [{ name, width, height }], names as Hyprland writes them
    property bool started: false

    readonly property var battery: UPower.devices.values.find(d => d.type === UPowerDeviceType.Pen || d.type === UPowerDeviceType.Tablet) || null
    readonly property var screens: Quickshell.screens.slice().sort((a, b) => a.x - b.x || a.y - b.y)

    // "wacom-intuos-s-pen" as "Wacom Intuos S"
    function titleOf(name) {
        const words = name.replace(/-(pen|stylus)(-\d+)?$/, "").split("-").filter(w => w)
        return words.map(w => w.charAt(0).toUpperCase() + w.slice(1)).join(" ")
    }

    function of(name) {
        return Object.assign({ width: 0, height: 0, output: "", area: null, keep: true, leftHanded: false, mouse: false }, (Config.tablet.devices || {})[name])
    }

    function set(name, changes) {
        const next = Object.assign({}, Config.tablet.devices)
        next[name] = Object.assign(of(name), changes)
        Config.set("tablet", "devices", next)
    }

    // An output is a monitor's name, "current" for the one in focus, or empty for all
    function outputName(output) {
        return output === "" ? "All monitors" : output === "current" ? "The monitor in focus" : output
    }

    // Width divided by height of what the tablet covers
    function shapeOf(output) {
        const one = output === "current" ? Monitors.mainScreen : screens.find(s => s.name === output)
        if (one) {
            return one.width / one.height
        }
        const right = Math.max(...screens.map(s => s.x + s.width))
        const bottom = Math.max(...screens.map(s => s.y + s.height))
        return (right - Math.min(...screens.map(s => s.x))) / (bottom - Math.min(...screens.map(s => s.y)))
    }

    // Keeps an area on the tablet and, if wanted, in the shape of the monitor
    function fit(tablet, area) {
        const smallest = 10
        let w = Math.max(smallest, Math.min(tablet.width, Number(area.w) || tablet.width))
        let h = Math.max(smallest, Math.min(tablet.height, Number(area.h) || tablet.height))
        const middle = { x: (Number(area.x) || 0) + w / 2, y: (Number(area.y) || 0) + h / 2 }
        if (tablet.keep) {
            const shape = shapeOf(tablet.output)
            if (w / h > shape) {
                w = h * shape
            } else {
                h = w / shape
            }
        }
        const round = v => Math.round(v * 100) / 100
        return {
            x: round(Math.max(0, Math.min(tablet.width - w, middle.x - w / 2))),
            y: round(Math.max(0, Math.min(tablet.height - h, middle.y - h / 2))),
            w: round(w), h: round(h)
        }
    }

    function areaOf(tablet) {
        return fit(tablet, tablet.area || { x: 0, y: 0, w: tablet.width, h: tablet.height })
    }

    // To the next monitor from left to right, for every connected tablet
    function next() {
        if (connected.length === 0) {
            Panels.say("pencil", "No drawing tablet is connected")
            return
        }
        const names = screens.map(s => s.name)
        const output = names[(names.indexOf(of(connected[0].name).output) + 1) % names.length]
        const all = Object.assign({}, Config.tablet.devices)
        for (const tablet of connected) {
            all[tablet.name] = Object.assign(of(tablet.name), { output: output })
        }
        Config.set("tablet", "devices", all)
        Panels.say("pencil", "Tablet on " + output)
    }

    // Everything is written out, also when it is the default: Hyprland keeps an old area
    // until the tablet is unplugged, and swaps its sides when "transform" is left out.
    readonly property string hyprlandRules: {
        const lines = []
        for (const name of Object.keys(Config.tablet.devices || {}).sort()) {
            const t = of(name)
            if (!/^[^\s"\\]+$/.test(name) || !(t.width > 0 && t.height > 0) || !/^[\w.-]*$/.test(t.output)) {
                continue
            }
            const a = areaOf(t)
            lines.push(`hl.device({ name = "${name}", output = "${t.output}", transform = 0, left_handed = ${!!t.leftHanded}, relative_input = ${!!t.mouse}, `
                + `active_area_position = { ${a.x}, ${a.y} }, active_area_size = { ${a.w}, ${a.h} } })`)
        }
        // -1 leaves the pen's own range alone
        const from = Math.max(0, Math.min(50, Number(Config.tablet.pressureFrom) || 0))
        const to = Math.max(60, Math.min(100, Number(Config.tablet.pressureTo) || 100))
        lines.push(`hl.config({ input = { tablettool = { eraser_button_mode = ${Config.tablet.eraserAsButton ? 1 : 0}, `
            + `pressure_range_min = ${from > 0 || to < 100 ? from / 100 : -1}, pressure_range_max = ${from > 0 || to < 100 ? to / 100 : -1} } } })`)
        return lines.join("\n")
    }

    function found(now) {
        const fresh = now.filter(t => !connected.some(c => c.name === t.name))
        connected = now
        const all = Object.assign({}, Config.tablet.devices)
        let changed = false
        for (const t of fresh) {
            const known = all[t.name]
            // One monitor to begin with: three side by side would distort a drawing
            if (!known || known.width !== t.width || known.height !== t.height) {
                all[t.name] = Object.assign(of(t.name), { width: t.width, height: t.height, area: null }, known ? {} : { output: Monitors.mainScreen.name })
                changed = true
            }
        }
        if (changed) {
            Config.set("tablet", "devices", all)
        }
        if (started && fresh.length > 0) {
            Panels.say("pencil", titleOf(fresh[0].name) + " connected")
        }
        started = true
    }

    Component.onCompleted: reader.running = true

    // Only the plain list has the sizes
    Process {
        id: reader
        command: ["hyprctl", "devices"]
        stdout: StdioCollector {
            onStreamFinished: {
                const all = []
                const each = /\tTablet at [0-9a-f]+:\n\t\t(.+)\n\t\t\tsize: ([\d.]+)x([\d.]+)mm/g
                for (let m = each.exec(text); m; m = each.exec(text)) {
                    if (Number(m[2]) > 0 && Number(m[3]) > 0) {
                        all.push({ name: m[1], width: Number(m[2]), height: Number(m[3]) })
                    }
                }
                root.found(all)
            }
        }
    }

    // Hyprland does not tell when a tablet comes or goes, but udev does
    Process {
        id: listener
        running: true
        command: ["stdbuf", "-oL", "udevadm", "monitor", "--udev", "--subsystem-match=input"]
        stdout: SplitParser {
            onRead: settle.restart()
        }
        onExited: again.start()
    }

    Timer {
        id: again
        interval: 30000
        onTriggered: listener.running = true
    }

    Timer {
        id: settle
        interval: 700
        onTriggered: reader.running = true
    }
}
