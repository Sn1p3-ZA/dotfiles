pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

import qs.modules.state
import qs.modules.theme
import qs.services

// Screenshots, screen recording, clipboard history and the small pickers
Singleton {
    id: root

    readonly property bool recording: recorder.running
    property string file: ""
    property date started: new Date()
    property int seconds: 0
    property string next: ""

    function script(name) {
        return Quickshell.shellPath("scripts/" + name + ".sh")
    }

    // An open panel would be in the picture, so close it and wait for it to fade
    function run(what) {
        Panels.close()
        next = what
        begin.restart()
    }

    function stop() {
        recorder.signal(2) // finishes the file properly
    }

    Timer {
        id: begin
        interval: 250
        onTriggered: {
            const what = root.next
            if (["region", "window", "screen"].includes(what)) {
                Quickshell.execDetached([root.script("screenshot"), what, Styling.hex(Styling.colors.accent)])
            } else if (what === "text") {
                Quickshell.execDetached([root.script("copy-text"), Styling.hex(Styling.colors.accent)])
            } else if (what === "qr") {
                Quickshell.execDetached([root.script("read-qr"), Styling.hex(Styling.colors.accent)])
            } else if (what === "clipboard" || what === "emoji") {
                Quickshell.execDetached([root.script(what)])
            } else if (what === "colour") {
                Quickshell.execDetached(["hyprpicker", "-a"])
            } else if (what === "record-screen") {
                root.record(["-w", Panels.focusedScreen().name])
            } else if (what === "record-region") {
                picker.running = true
            }
        }
    }

    // Instant replay: the last seconds are kept in memory and only saved on request
    readonly property bool replayWanted: Config.capture.replay === "always" || (Config.capture.replay === "games" && Focus.games.length > 0)
    readonly property bool replayReady: replayer.running

    onReplayWantedChanged: startReplay()
    Component.onCompleted: startReplay()

    function startReplay() {
        replayer.running = false
        if (replayWanted) {
            const game = Hyprland.toplevels.values.find(t => Focus.games.includes("0x" + t.address))
            const monitor = game && game.monitor ? game.monitor.name : Panels.focusedScreen().name
            replayer.command = ["sh", "-c", 'mkdir -p "$0" && exec gpu-screen-recorder "$@"', Quickshell.env("HOME") + "/Videos/Replays",
                "-w", monitor, "-f", "60", "-a", "default_output", "-c", "mp4", "-replay-storage", "ram",
                "-r", String(Math.max(5, Math.min(300, Config.capture.replaySeconds))), "-o", Quickshell.env("HOME") + "/Videos/Replays"]
            replayer.running = true
        }
    }

    function saveReplay() {
        if (replayReady) {
            replayer.signal(10) // it prints the file name when done
            Panels.say("history", "Saving the last " + Config.capture.replaySeconds + " seconds")
        } else {
            Panels.say("history", Config.capture.replay === "games" ? "Replay is only on while a game is open" : "Replay is off")
        }
    }

    Process {
        id: replayer
        stdout: SplitParser {
            onRead: line => {
                if (line.startsWith("/")) {
                    teller.createObject(root, { path: line }).running = true
                }
            }
        }
        stderr: SplitParser {
            onRead: line => {
                if (/error/i.test(line)) {
                    replayer.trouble = line
                }
            }
        }
        property string trouble: ""
        onStarted: trouble = ""
        onExited: code => {
            if (code !== 0 && root.replayWanted && trouble !== "") {
                Quickshell.execDetached(["notify-send", "-a", "Recording", "Instant replay stopped", trouble])
            }
        }
    }

    Component {
        id: teller

        Process {
            id: told

            property string path

            command: ["notify-send", "-a", "Recording", "-A", "play=Play", "-A", "open=Show in folder", "Replay saved", path]
            stdout: StdioCollector {
                onStreamFinished: root.show(text.trim(), told.path)
            }
            onExited: destroy()
        }
    }

    function show(what, path) {
        if (what === "play") {
            Quickshell.execDetached(["xdg-open", path])
        } else if (what === "open") {
            Apps.openFolder(path.replace(/\/[^/]+$/, ""))
        }
    }

    function record(area) {
        if (recording) {
            return
        }
        file = Quickshell.env("HOME") + "/Videos/Recordings/" + Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH-mm-ss") + ".mp4"
        // Joined into one track, because most players play only the first
        const heard = (Config.capture.sound ? ["default_output"] : []).concat(Config.capture.mic ? ["default_input"] : []).join("|")
        // It creates the folder itself
        recorder.command = ["gpu-screen-recorder"].concat(area, ["-f", "60"], heard ? ["-a", heard] : [], ["-o", file])
        if (Config.capture.mic && Audio.micMuted) {
            Panels.say("mic-off", "Your microphone is muted")
        }
        started = new Date()
        seconds = 0
        recorder.running = true
    }

    Process {
        id: picker
        command: ["slurp", "-f", "%wx%h+%x+%y", "-b", "00000066", "-c", Styling.hex(Styling.colors.accent) + "ff"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (/^\d+x\d+\+-?\d+\+-?\d+$/.test(text.trim())) {
                    root.record(["-w", "region", "-region", text.trim()])
                }
            }
        }
    }

    Process {
        id: recorder
        stderr: StdioCollector {
            id: errors
        }
        onExited: code => {
            if (code === 0) {
                saved.running = true
            } else {
                Quickshell.execDetached(["notify-send", "-a", "Recording", "Recording failed", errors.text.trim().split("\n").pop()])
            }
        }
    }

    Process {
        id: saved
        command: ["notify-send", "-a", "Recording", "-A", "play=Play", "-A", "open=Show in folder", "Recording saved", root.file]
        stdout: StdioCollector {
            onStreamFinished: root.show(text.trim(), root.file)
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.recording
        onTriggered: root.seconds = Math.round((Date.now() - root.started.getTime()) / 1000)
    }

    // Clipboard history. cliphist skips what password managers mark as secret.
    Repeat {
        command: ["wl-paste", "--type", "text", "--watch", "cliphist", "-max-items", "200", "store"]
    }

    Repeat {
        command: ["wl-paste", "--type", "image", "--watch", "cliphist", "-max-items", "200", "store"]
    }

    component Repeat: Process {
        id: process
        running: true
        onExited: again.start()

        readonly property Timer again: Timer {
            interval: 30000
            onTriggered: process.running = true
        }
    }
}
