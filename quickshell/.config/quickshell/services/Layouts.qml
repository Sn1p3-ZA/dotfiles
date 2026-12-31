pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland

import qs.modules.state
import qs.services

// How windows lie on a workspace: tiled, side by side in a row that scrolls, or loose.
// The choice is kept per workspace in settings.json; Monitors turns
// scrolling into a rule, and floating is done here.
Singleton {
    id: root

    readonly property var names: ["tiling", "scrolling", "floating"]
    readonly property var icons: ({ tiling: "layout-grid", scrolling: "panel-top", floating: "app-window" })
    readonly property int workspace: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 0
    readonly property string current: of(workspace)

    function of(id) {
        const chosen = (Config.monitors.layouts || {})[id]
        return names.includes(chosen) ? chosen : "tiling"
    }

    function next() {
        choose(names[(names.indexOf(current) + 1) % names.length])
    }

    function choose(name) {
        const id = workspace
        if (id < 1 || !names.includes(name)) {
            return // the scratchpad keeps its own look
        }
        const was = of(id)
        const layouts = Object.assign({}, Config.monitors.layouts)
        delete layouts[id]
        if (name !== "tiling") {
            layouts[id] = name
        }
        Config.set("monitors", "layouts", layouts)
        if (name === "floating" || was === "floating") {
            loosen(id, name === "floating")
        }
        Panels.say(icons[name], `Workspace ${id}: ${name}`)
    }

    // Windows that open on a floating workspace, or are moved to one
    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (event.name === "openwindow" || event.name === "movewindowv2") {
                const id = Number(event.data.split(",")[1])
                if (id > 0 && root.of(id) === "floating") {
                    root.loosen(id, true)
                }
            }
        }
    }

    // Hyprland has no floating layout, so this floats windows one by one. The tag remembers which ones were tiled, so
    // that dialogs stay loose when the others go back.
    function loosen(id, loose) {
        const each = loose
            ? 'if not w.floating then d(hl.dsp.window.float({ action = "enable", window = a })) d(hl.dsp.window.tag({ tag = "+loose", window = a })) end'
            : 'for _, t in ipairs(w.tags or {}) do if t:find("^loose") then d(hl.dsp.window.float({ action = "disable", window = a })) d(hl.dsp.window.tag({ tag = "-loose", window = a })) break end end'
        Quickshell.execDetached(["hyprctl", "eval",
            `local d = hl.dispatch for _, w in ipairs(hl.get_windows()) do if w.workspace and w.workspace.id == ${id} then local a = "address:" .. w.address ${each} end end`])
    }
}
