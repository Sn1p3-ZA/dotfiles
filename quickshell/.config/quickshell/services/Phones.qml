pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.services

// Phones and tablets, through KDE Connect. scripts/phones.py does the talking.
Singleton {
    id: root

    property var all: []            // see device() in phones.py
    property bool available: false  // KDE Connect is running
    property string problem: ""
    property string busy: ""        // the action being done, as "action id"

    readonly property var paired: all.filter(d => d.paired)
    readonly property var connected: paired.filter(d => d.reachable)
    readonly property var nearby: all.filter(d => !d.paired && d.reachable)

    function iconOf(device) {
        return ({ phone: "smartphone", smartphone: "smartphone", tablet: "tablet", desktop: "monitor", laptop: "monitor" })[device.type] || "smartphone"
    }

    function statusOf(device) {
        if (!device.reachable) {
            return "Not connected"
        }
        return device.battery < 0 ? "Connected" : device.battery + "%" + (device.charging ? ", charging" : "")
    }

    function refresh() {
        reader.running = true
    }

    // Looks for devices on the network
    function search() {
        problem = ""
        Quickshell.execDetached(["kdeconnect-cli", "--refresh"])
        refresh()
    }

    function run(action, device) {
        if (busy !== "") {
            return
        }
        problem = ""
        busy = action + " " + device.id
        worker.command = [Quickshell.shellPath("scripts/phones.py"), action, device.id]
        worker.running = true
    }

    Component.onCompleted: refresh()

    Process {
        id: reader
        command: [Quickshell.shellPath("scripts/phones.py"), "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const found = text.trim() === "" ? null : JSON.parse(text)
                root.available = found !== null
                root.all = found || []
            }
        }
    }

    Process {
        id: worker
        stdout: StdioCollector {
            id: answer
            waitForEnd: true
        }
        stderr: StdioCollector {
            id: errors
            waitForEnd: true
        }
        onExited: code => {
            const action = root.busy.split(" ")[0]
            root.busy = ""
            if (code !== 0) {
                root.problem = errors.text.trim().split("\n").pop() || "That did not work"
            } else if (action === "browse") {
                Apps.openFolder(answer.text.trim())
            }
            root.refresh()
        }
    }

    // Prints a line whenever KDE Connect reports a change
    Process {
        id: listener
        running: true
        command: ["gdbus", "monitor", "--session", "--dest", "org.kde.kdeconnect"]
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
        interval: 300
        onTriggered: root.refresh()
    }
}
