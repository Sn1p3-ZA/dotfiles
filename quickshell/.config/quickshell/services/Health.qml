pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.modules.state
import qs.services

// Things on this machine that need attention: a restart after a kernel update, a
// Quickshell built for another Qt, a nearly full disk, or a loop. See scripts/health.sh.
Singleton {
    id: root

    property var problems: [] // [{ kind, text }]
    property var told: [] // kinds that were announced and are still there

    readonly property var actions: ({
        reboot: { icon: "rotate-cw", label: "Restart…", title: "Restart needed" },
        quickshell: { icon: "refresh-cw", label: "Rebuild", title: "Quickshell needs a rebuild" },
        disk: { icon: "hard-drive", label: "Clean up", title: "Disk almost full" },
        space: { icon: "hard-drive", label: "Look", title: "Session space almost full" },
        runaway: { icon: "cpu", label: "Look", title: "Something is working nonstop" }
    })

    function check() {
        reader.running = true
    }

    function fix(kind) {
        if (kind === "reboot") {
            Panels.toggle("power")
        } else {
            runInTerminal({ disk: "clean-caches", quickshell: "rebuild-quickshell" }[kind] || "desktop-doctor")
        }
    }

    // One of the commands in bin/.local/bin
    function runInTerminal(name) {
        Quickshell.execDetached([Config.apps.terminal, "sh", "-c", 'PATH="$HOME/.local/bin:$PATH" "$0"; printf "\\nPress Enter to close"; read -r _', name])
    }

    Timer {
        interval: 5 * 60 * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.check()
    }

    Process {
        id: reader
        command: [Quickshell.shellPath("scripts/health.sh")]
        stdout: StdioCollector {
            onStreamFinished: {
                root.problems = text.split("\n").filter(l => l.includes("|")).map(l => ({ kind: l.split("|")[0], text: l.split("|").slice(1).join("|") }))
                // A restart or rebuild can wait, so those only get the icon in the bar
                const urgent = root.problems.filter(p => ["disk", "space", "runaway"].includes(p.kind))
                for (const problem of urgent.filter(p => !root.told.includes(p.kind))) {
                    Quickshell.execDetached(["notify-send", "-a", "Desktop", root.actions[problem.kind].title, problem.text])
                }
                root.told = urgent.map(p => p.kind)
            }
        }
    }
}
