pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.services

// Websites that open as apps. The webapp command in bin/.local/bin does the work
Singleton {
    id: root

    readonly property string command: Quickshell.env("HOME") + "/.local/bin/webapp"
    property var all: [] // [{ name, url, id, icon }]
    property string problem: ""
    readonly property bool busy: worker.running

    signal added

    function refresh() {
        reader.running = true
    }

    // An empty name uses the site's own
    function add(name, url) {
        run(["add", name, url])
    }

    function remove(app) {
        if (Apps.isPinned(app.id)) {
            Apps.togglePin(app.id)
        }
        run(["remove", app.name])
    }

    function open(app) {
        Quickshell.execDetached(["gtk-launch", app.id])
    }

    function run(args) {
        if (busy) {
            return
        }
        problem = ""
        worker.adding = args[0] === "add"
        worker.command = [command].concat(args)
        worker.running = true
    }

    Process {
        id: reader
        command: [root.command, "list", "--json"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.trim() !== "") {
                    root.all = JSON.parse(text)
                }
            }
        }
    }

    Process {
        id: worker

        property bool adding: false

        stderr: StdioCollector {
            id: errors
            waitForEnd: true
        }
        onExited: code => {
            if (code !== 0) {
                root.problem = errors.text.trim().split("\n").pop() || "That did not work"
            } else if (adding) {
                root.added()
            }
            root.refresh()
        }
    }
}
