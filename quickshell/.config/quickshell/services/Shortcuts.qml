pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// The keybinds Hyprland is really using, read from the descriptions in keybinds.lua.
// A description looks like "Apps: Open a terminal".
//
// Settings can change them. The changes go to hyprland/shortcuts.lua, which keybinds.lua
// reads. A shortcut is known by the keys that keybinds.lua gives it.
Singleton {
    id: root

    property var groups: [] // [{ name, items: [{ keys, text }] }]

    readonly property var names: ({
        mouse_down: "Scroll", mouse_up: "Scroll", "mouse:272": "Drag", "mouse:273": "Right-drag",
        left: "Left", right: "Right", up: "Up", down: "Down", slash: "/", period: ".", comma: ",", minus: "-", equal: "=", bracketleft: "[", bracketright: "]", semicolon: ";", apostrophe: "'", grave: "`", backslash: "\\", Prior: "Page Up", Next: "Page Down", BackSpace: "Backspace", Return: "Enter", space: "Space",
        XF86AudioRaiseVolume: "Volume up", XF86AudioLowerVolume: "Volume down", XF86AudioMute: "Mute", XF86AudioMicMute: "Mic mute",
        XF86MonBrightnessUp: "Brighter", XF86MonBrightnessDown: "Darker", XF86AudioPlay: "Play", XF86AudioNext: "Next", XF86AudioPrev: "Previous"
    })

    // For Settings: [{ id, group, text, fixed }], and the binds without a description
    property var list: []
    property var unnamed: []
    readonly property var apps: Array.from(Config.shortcuts.apps) // [{ id, name, keys }]

    function refresh() {
        reader.running = true
    }

    function refreshList() {
        refresh()
        lister.running = true
    }

    function keysOf(bind) {
        return pretty(combine(bind))
    }

    function combine(bind) {
        const mods = [[64, "SUPER"], [4, "CTRL"], [8, "ALT"], [1, "SHIFT"]].filter(m => bind.modmask & m[0]).map(m => m[1])
        return mods.concat([bind.key]).join(" + ")
    }

    // "SUPER + slash" as "Super + /"
    function pretty(keys) {
        const mods = { SUPER: "Super", CTRL: "Ctrl", ALT: "Alt", SHIFT: "Shift" }
        return keys.split(" + ").map(k => mods[k] || names[k] || (k.length === 1 ? k.toUpperCase() : k)).join(" + ")
    }

    // The same for every order and spelling
    function plain(keys) {
        return keys.toLowerCase().split(" + ").sort().join("+")
    }

    function valid(keys) {
        return /^((SUPER|CTRL|ALT|SHIFT) \+ )*[A-Za-z0-9_]+$/.test(keys)
    }

    function current(id) {
        const own = (Config.shortcuts.changed || {})[id]
        return own === undefined ? id : own
    }

    function isChanged(id) {
        return (Config.shortcuts.changed || {})[id] !== undefined
    }

    // What already has these keys: { name, id, app, fixed }, or null
    function user(keys, except) {
        const wanted = plain(keys)
        const own = list.find(b => b.id !== except && current(b.id) !== "" && plain(current(b.id)) === wanted)
        if (own) {
            return { name: own.text, id: own.id, fixed: own.fixed }
        }
        const app = apps.find(a => a.id !== except && plain(a.keys) === wanted)
        if (app) {
            return { name: app.name, app: app.id }
        }
        return unnamed.some(k => plain(k) === wanted) ? { name: "another program or a media key", fixed: true } : null
    }

    // Takes the keys away from whatever has them now
    function free(keys, except) {
        const other = user(keys, except)
        if (other && other.app) {
            removeApp(other.app)
        } else if (other && !other.fixed) {
            change(other.id, "")
        }
    }

    // Empty keys turn it off
    function change(id, keys) {
        const next = Object.assign({}, Config.shortcuts.changed)
        if (keys !== "" && plain(keys) === plain(id)) {
            delete next[id]
        } else {
            next[id] = keys
        }
        Config.set("shortcuts", "changed", next)
    }

    function setApp(id, name, keys) {
        const others = apps.filter(a => a.id !== id)
        Config.set("shortcuts", "apps", others.concat([{ id: id, name: name, keys: keys }]).sort((a, b) => a.name.localeCompare(b.name)))
    }

    function removeApp(id) {
        Config.set("shortcuts", "apps", apps.filter(a => a.id !== id))
    }

    // Window classes an app can have, in small letters
    function classesOf(id) {
        const entry = Apps.entry(id)
        const all = [entry ? entry.startupClass : "", id, id.split(".").pop()]
        return all.filter(c => c).map(c => c.toLowerCase()).filter((c, i, list) => list.indexOf(c) === i)
    }

    Process {
        id: reader
        command: ["hyprctl", "binds", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                const all = new Map()
                const binds = JSON.parse(text)
                root.unnamed = binds.filter(b => !b.description && b.key).map(root.combine)
                for (const bind of binds) {
                    const match = /^([^:]+): (.+)$/.exec(bind.description || "")
                    if (!match) {
                        continue
                    }
                    if (!all.has(match[1])) {
                        all.set(match[1], [])
                    }
                    const items = all.get(match[1])
                    const same = items.find(i => i.text === match[2])
                    const keys = root.keysOf(bind).replace(/(Left|Right|Up|Down)$/, "Arrows")
                    if (!same) {
                        items.push({ keys: keys, text: match[2] })
                    } else if (same.keys !== keys) {
                        // One action on a run of keys, such as 1 to 9
                        same.keys = /\d$/.test(keys) ? same.keys.replace(/\d( … \d)?$/, first => first[0] + " … " + keys.slice(-1)) : same.keys + ", " + keys
                    }
                }
                root.groups = Array.from(all, ([name, items]) => ({ name: name, items: items }))
            }
        }
    }

    Process {
        id: lister
        command: ["lua", Quickshell.shellPath("scripts/shortcuts.lua"), (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/hypr"]
        stdout: StdioCollector {
            onStreamFinished: {
                const all = []
                for (const line of text.split("\n").filter(l => l !== "")) {
                    const bind = JSON.parse(line)
                    const match = /^([^:]+): (.+)$/.exec(bind.description)
                    if (match) {
                        all.push({ id: bind.keys, group: match[1], text: match[2], fixed: bind.fixed })
                    }
                }
                // One action on a run of keys, such as 1 to 9, stays as it is
                const count = b => all.filter(o => o.group === b.group && o.text === b.text).length
                root.list = all.map(b => Object.assign(b, { fixed: b.fixed || count(b) > 1 }))
            }
        }
    }
}
