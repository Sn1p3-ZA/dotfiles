pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.modules.state
import qs.services

// Wallpapers that change by themselves: your own by the time of day, or a picture of the
// day. A monitor with its own picture keeps it.
Singleton {
    id: root

    readonly property string source: Config.wallpaper.source
    readonly property bool daily: source === "bing" || source === "nasa"
    readonly property string folder: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/wallpapers"
    readonly property bool bright: Config.within(Time.now, Config.wallpaper.brightFrom, Config.wallpaper.brightTo)

    property string picture: "" // the picture of the day
    property string title: ""
    property string from: ""    // the source it came from
    property bool sorted: false // the folder has been split into day and night
    property string problem: ""
    readonly property bool busy: fetcher.running || splitter.running

    // False while the first picture is on its way
    readonly property bool ready: source === "own" || path !== "" || problem !== ""

    // For hyprpaper; empty leaves it to the other settings
    readonly property string path: {
        if (daily) {
            return from === source ? picture : ""
        }
        return source === "time" && sorted ? `${folder}/${bright ? "day" : "night"}` : ""
    }

    // Reads source, not daily: that may still hold its old value in onSourceChanged
    function refresh() {
        problem = ""
        if (source === "bing" || source === "nasa") {
            if (!fetcher.running) {
                fetcher.source = source
                fetcher.running = true
            }
        } else if (source === "time") {
            splitter.running = true
        }
    }

    // A copy among your own pictures
    function keep() {
        if (picture !== "") {
            Quickshell.execDetached(["cp", "-n", "--", picture, Config.expandHome(Config.wallpaper.folder)])
        }
    }

    onSourceChanged: refresh()
    Component.onCompleted: refresh()

    readonly property string pictures: Config.expandHome(Config.wallpaper.folder)
    onPicturesChanged: {
        sorted = false
        refresh()
    }

    // Also sorts pictures that were added since
    onBrightChanged: {
        if (source === "time") {
            refresh()
        }
    }

    Timer {
        interval: root.problem !== "" ? 5 * 60000 : 3 * 3600000
        repeat: true
        running: root.daily
        onTriggered: root.refresh()
    }

    Process {
        id: fetcher
        property string source: ""
        command: [Quickshell.shellPath("scripts/wallpaper.sh"), "daily", source, root.folder + "/daily"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [path, title] = text.trim().split("\t")
                if (path) {
                    root.picture = path
                    root.title = title || ""
                    root.from = fetcher.source
                }
            }
        }
        onExited: code => {
            root.problem = code === 0 ? "" : "Could not get today's picture"
            if (source !== root.source) {
                root.refresh()
            }
        }
    }

    Process {
        id: splitter
        command: [Quickshell.shellPath("scripts/wallpaper.sh"), "split", root.pictures, root.folder]
        onExited: code => {
            root.sorted = code === 0
            root.problem = code === 0 ? "" : "No pictures in this folder"
        }
    }
}
