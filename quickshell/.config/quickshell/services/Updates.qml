pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.services

// Pending system updates, and Arch news that has not been read. Checked only when asked, from Settings > About.
Singleton {
    id: root

    property var names: []
    property string problem: ""
    property bool checked: false
    readonly property int count: names.length
    readonly property bool checking: reader.running

    property var news: []           // see fetch() in bin/.local/bin/arch-news, newest first
    property string newsProblem: ""
    readonly property string newsCommand: Quickshell.env("HOME") + "/.local/bin/arch-news"

    function check() {
        reader.running = true
        newsReader.running = true
    }

    function newsRead() {
        if (news.length > 0) {
            Quickshell.execDetached([newsCommand, "--mark-read", String(news[0].time)])
            news = []
        }
    }

    function install() {
        Health.runInTerminal("update-system")
    }

    Process {
        id: reader
        command: ["checkupdates", "--nocolor"]
        stdout: StdioCollector {
            onStreamFinished: root.names = text.split("\n").filter(l => l !== "").map(l => l.split(" ")[0])
        }
        // 2 means there are none
        onExited: code => {
            root.checked = true
            root.problem = code === 0 || code === 2 ? "" : "Could not check for updates"
        }
    }

    Process {
        id: newsReader
        command: [root.newsCommand, "--json"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.trim() !== "") {
                    root.news = JSON.parse(text)
                }
            }
        }
        onExited: code => root.newsProblem = code === 0 ? "" : "Could not read the Arch news"
    }
}
