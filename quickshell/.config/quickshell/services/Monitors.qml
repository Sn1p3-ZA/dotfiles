pragma Singleton

import QtQuick
import Quickshell

import qs.services

// Which monitor is the main one, and which workspaces belong to each.
Singleton {
    id: root

    readonly property var mainScreen: Quickshell.screens.find(s => s.name === Config.monitors.main) || Quickshell.screens[0]

    function workspacesFor(monitorName) {
        const all = Config.monitors.workspaces || {}
        return Array.from(all[monitorName] || []).map(Number).filter(n => Number.isInteger(n) && n > 0 && n < 100)
    }

    // To choose from: those of the connected monitors, or 1 to 10 when none are set
    readonly property var choices: {
        const own = Quickshell.screens.reduce((all, s) => all.concat(workspacesFor(s.name)), []).sort((a, b) => a - b)
        return own.length > 0 ? own : Array.from({ length: 10 }, (_, i) => i + 1)
    }

    // The first workspace of each set is the one its monitor starts on
    readonly property string hyprlandRules: {
        const lines = []
        for (const name of Object.keys(Config.monitors.workspaces || {})) {
            if (!/^[\w.-]+$/.test(name)) {
                continue
            }
            workspacesFor(name).forEach((id, index) => {
                const start = index === 0 ? ", default = true" : ""
                const scroll = Layouts.of(id) === "scrolling" ? ', layout = "scrolling"' : ""
                lines.push(`hl.workspace_rule({ workspace = "${id}", monitor = "${name}"${start}${scroll} })`)
            })
        }
        return lines.join("\n")
    }
}
