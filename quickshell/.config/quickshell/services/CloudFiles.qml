pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.services

// Finds files in the cloud accounts by name, for the command menu. scripts/cloud-search.py
// keeps the lists of names on this machine, so nothing is asked over the network.
Singleton {
    id: root

    property string question: ""  // as typed
    property var answer: ({ question: "", found: [] })
    readonly property var found: answer.question === question ? answer.found : []
    property bool listing: false  // the lists are being made or refreshed
    property string problem: ""

    // While the menu is open
    function start() {
        if (Cloud.connected.length > 0) {
            searcher.running = true
            refresh()
        }
    }

    function stop() {
        question = ""
        searcher.running = false
    }

    function ask(text) {
        question = text.trim()
        if (searcher.running && question !== "") {
            searcher.write(question + "\n")
        }
    }

    // The script decides whether it is time
    function refresh() {
        if (Cloud.connected.length > 0) {
            updater.running = true
        }
    }

    // In the folder: shows it there instead of opening it
    function open(file, inFolder) {
        checker.then = inFolder ? [Config.apps.files, "--select", file.path] : file.dir ? [Config.apps.files, file.path] : ["xdg-open", file.path]
        checker.exec(["test", "-e", file.path])
    }

    Timer {
        interval: 30 * 60000
        repeat: true
        running: Cloud.connected.length > 0
        onTriggered: root.refresh()
    }

    // A new account, or the first look after login
    Connections {
        target: Cloud
        function onConnectedChanged() {
            soon.restart()
        }
    }

    Timer {
        id: soon
        interval: 20000
        onTriggered: root.refresh()
    }

    Process {
        id: searcher
        command: [Quickshell.shellPath("scripts/cloud-search.py"), "serve"]
        stdinEnabled: true
        // What was typed while it started
        onStarted: root.ask(root.question)
        stdout: SplitParser {
            onRead: line => {
                const read = JSON.parse(line)
                if (read.question === root.question) {
                    root.answer = read
                }
            }
        }
    }

    Process {
        id: updater
        command: [Quickshell.shellPath("scripts/cloud-search.py"), "update"]
        onRunningChanged: root.listing = running
        stderr: StdioCollector {
            id: errors
            waitForEnd: true
        }
        onExited: code => {
            root.problem = code === 0 ? "" : errors.text.trim().split("\n").pop()
            root.ask(root.question) // there may be more to find now
        }
    }

    Process {
        id: checker

        property var then: []

        onExited: code => {
            if (code === 0) {
                Quickshell.execDetached(then)
            } else {
                Quickshell.execDetached(["notify-send", "-a", "Cloud storage", "This is no longer there", "It was moved or removed, or its account does not answer."])
            }
        }
    }
}
