pragma Singleton

import Quickshell
import Quickshell.Io

import qs.services

// Lock, log out and power
Singleton {
    id: root

    property var unfinished: [] // what a shutdown would cut off, one sentence each

    function check() {
        reader.running = true
    }

    Process {
        id: reader
        command: [Quickshell.shellPath("scripts/busy.sh")]
        stdout: StdioCollector {
            onStreamFinished: root.unfinished = text.split("\n").filter(l => l !== "").concat(Capture.recording ? ["The screen is being recorded"] : [])
        }
    }

    readonly property var actions: [
        { key: "lock", name: "Lock", icon: "lock", confirm: false },
        { key: "logout", name: "Log out", icon: "log-out", confirm: true },
        { key: "suspend", name: "Suspend", icon: "moon", confirm: true },
        { key: "restart", name: "Restart", icon: "rotate-cw", confirm: true },
        { key: "shutdown", name: "Shut down", icon: "power", confirm: true }
    ]

    function run(key) {
        Quickshell.execDetached({
            lock: ["loginctl", "lock-session"],
            logout: ["hyprctl", "dispatch", "hl.dsp.exit()"],
            suspend: ["systemctl", "suspend"],
            restart: ["systemctl", "reboot"],
            shutdown: ["systemctl", "poweroff"]
        }[key])
    }
}
