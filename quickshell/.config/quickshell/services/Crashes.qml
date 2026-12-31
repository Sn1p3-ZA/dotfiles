pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.modules.state
import qs.services

// Says when an app has crashed. Nothing leaves this computer until "Ask Claude why" is
// clicked, and then only what scripts/crash.sh prints.
Singleton {
    id: root

    property var last: ({}) // program to the time it was last mentioned

    // Programs being developed crash all the time, so only installed ones count
    function worthTelling(entry) {
        const path = entry.COREDUMP_EXE || ""
        const command = entry.COREDUMP_CMDLINE || ""
        return /^\/(usr|opt|app)\//.test(path) && !/(^|[\s'"=])\/tmp\//.test(command)
    }

    function read(line) {
        let entry
        try {
            entry = JSON.parse(line)
        } catch (error) {
            return
        }
        const name = String(entry.COREDUMP_COMM || "An app")
        const now = Date.now()
        if (!worthTelling(entry) || now - (last[name] || 0) < 10 * 60000) {
            return
        }
        last[name] = now
        teller.createObject(root, { name: name, pid: String(entry.COREDUMP_PID) }).running = true
    }

    // Only this user's crashes. The last few seconds are read again, in case it was the
    // shell itself.
    Process {
        id: watcher
        running: true
        command: ["sh", "-c", 'exec journalctl -f -o json --since "-15s" MESSAGE_ID=fc2e22bc6ee647b6b90729ab34a250b1 COREDUMP_UID="$(id -u)"']
        stdout: SplitParser {
            onRead: line => root.read(line)
        }
        onExited: again.start()
    }

    Timer {
        id: again
        interval: 30000
        onTriggered: watcher.running = true
    }

    Component {
        id: teller

        Process {
            id: process

            property string name
            property string pid

            command: ["notify-send", "-a", "Crash", "-A", "why=Ask Claude why", `${name} crashed`, "Claude gets the crash report, without file names of yours or the command it ran."]
            stdout: StdioCollector {
                onStreamFinished: {
                    if (text.trim() === "why") {
                        reporter.createObject(root, { name: process.name, pid: process.pid }).running = true
                    }
                }
            }
            onExited: destroy()
        }
    }

    Component {
        id: reporter

        Process {
            id: report

            property string name
            property string pid

            command: [Quickshell.shellPath("scripts/crash.sh"), pid]
            stdout: StdioCollector {
                onStreamFinished: Chat.askAbout(`${report.name} crashed on my Arch Linux desktop. What most likely went wrong, and what can I do about it?`, text)
            }
            onExited: destroy()
        }
    }
}
