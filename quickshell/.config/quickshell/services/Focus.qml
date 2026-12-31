pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

import qs.modules.state
import qs.services

// Focus modes and the bedtime alert
Singleton {
    id: root

    readonly property var names: ["work", "gaming", "drawing", "sleep"]
    readonly property var icons: ({ work: "briefcase", gaming: "gamepad-2", drawing: "pencil", sleep: "bed" })
    property string active: ""
    property var before: null // what to put back when the mode ends

    function titleOf(name) {
        return name === "" ? "Off" : name.charAt(0).toUpperCase() + name.slice(1)
    }

    function rulesOf(name) {
        return Object.assign({}, Config.defaults.focus.modes[name], (Config.focus.modes || {})[name])
    }

    function setRule(name, key, on) {
        const next = Object.assign({}, Config.focus.modes)
        next[name] = Object.assign(rulesOf(name), { [key]: on })
        Config.set("focus", "modes", next)
        if (active === name) {
            apply(next[name])
        }
    }

    function setMode(name) {
        if (active === name || (name !== "" && !names.includes(name))) {
            return
        }
        if (active === "") {
            before = { quiet: Notifications.doNotDisturb, stayAwake: Comfort.stayAwake, nightLight: Comfort.nightLight }
        }
        active = name
        if (name === "") {
            apply(before)
            before = null
        } else {
            apply(rulesOf(name))
        }
    }

    function apply(rules) {
        Notifications.doNotDisturb = rules.quiet
        Comfort.stayAwake = rules.stayAwake
        if (Comfort.nightLight !== rules.nightLight) {
            Comfort.setNightLight(rules.nightLight)
        }
    }

    // What the mode changes in Hyprland, on top of its config files. A reload puts
    // the files' values back, and then these are applied again.
    readonly property string windowConfig: {
        const rules = active === "" ? {} : rulesOf(active)
        return [
            rules.calm && "hl.config({ animations = { enabled = false }, decoration = { blur = { enabled = false }, shadow = { enabled = false } } })",
            rules.noGaps && "hl.config({ general = { gaps_in = 0, gaps_out = 0 }, decoration = { rounding = 0 } })",
            rules.tearing && "hl.config({ general = { allow_tearing = true } })"
        ].filter(l => l).join(" ")
    }
    onWindowConfigChanged: Quickshell.execDetached(["hyprctl", "reload"])

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "configreloaded" && root.windowConfig !== "") {
                Quickshell.execDetached(["hyprctl", "eval", root.windowConfig])
            } else if (event.name === "openwindow" || event.name === "closewindow") {
                look.restart()
            }
        }
    }

    // Gaming mode comes on with the first game and goes when the last one closes.
    // Turning it off by hand lasts until the next game.
    property var games: [] // window addresses
    property bool byItself: false

    onActiveChanged: byItself = false

    function gamesFound(now) {
        // rules.lua lets windows with this tag tear
        for (const address of now.filter(a => !games.includes(a))) {
            Quickshell.execDetached(["hyprctl", "dispatch", `hl.dsp.window.tag({ tag = "+game", window = "address:${address}" })`])
        }
        const before = games.length
        games = now
        if (now.length > 0 && before === 0 && active === "" && Config.focus.autoGaming) {
            setMode("gaming")
            byItself = true
        } else if (now.length === 0 && byItself) {
            setMode("")
        }
    }

    // Launchers close their window before the game opens its own
    Timer {
        id: look
        interval: 3000
        running: true
        onTriggered: finder.running = true
    }

    Process {
        id: finder
        command: [Quickshell.shellPath("scripts/games.sh")]
        stdout: StdioCollector {
            onStreamFinished: root.gamesFound(text.split("\n").filter(l => /^0x[0-9a-f]+$/.test(l)))
        }
    }

    // Bedtime. The clock changes once a minute, so this matches once a day.
    readonly property string minute: Qt.formatDateTime(Time.now, "HH:mm")
    onMinuteChanged: {
        const wanted = Config.minutesOf(Config.focus.bedtimeAt)
        if (Config.focus.bedtime && wanted >= 0 && Config.minutesOf(minute) === wanted) {
            remind()
        }
    }

    function remind() {
        Comfort.setNightLight(true)
        alert.running = true
    }

    Process {
        id: alert
        command: ["notify-send", "-a", "Bedtime", "-u", "critical", "-A", `snooze=Snooze ${Config.focus.snoozeMinutes} min`, "-A", "sleep=Sleep mode", "Time to stop", "It is " + Time.time + ". Tomorrow is another day."]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.trim() === "snooze") {
                    snooze.restart()
                } else if (text.trim() === "sleep") {
                    root.setMode("sleep")
                }
            }
        }
    }

    Timer {
        id: snooze
        interval: Math.max(1, Config.focus.snoozeMinutes) * 60000
        onTriggered: root.remind()
    }
}
