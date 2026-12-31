pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Countdown timers. Kept in a file, so they survive the shell restarting.
Singleton {
    id: root

    readonly property var list: Array.from(adapter.timers) // [{ id, name, end }]
    property double now: Date.now()

    function start(minutes, name) {
        const end = Date.now() + minutes * 60000
        save(list.concat([{ id: end, name: name || `${minutes} minute timer`, end: end }]).sort((a, b) => a.end - b.end))
        now = Date.now()
    }

    function cancel(id) {
        save(list.filter(t => t.id !== id))
    }

    function save(next) {
        adapter.timers = next
        file.writeAdapter()
    }

    function left(timer) {
        const seconds = Math.max(0, Math.ceil((timer.end - now) / 1000))
        const pad = n => String(n).padStart(2, "0")
        const h = Math.floor(seconds / 3600)
        return (h > 0 ? h + ":" + pad(Math.floor(seconds / 60) % 60) : Math.floor(seconds / 60)) + ":" + pad(seconds % 60)
    }

    Timer {
        interval: 1000
        repeat: true
        triggeredOnStart: true
        running: root.list.length > 0
        onTriggered: {
            root.now = Date.now()
            const done = root.list.filter(t => t.end <= root.now)
            if (done.length > 0) {
                root.save(root.list.filter(t => t.end > root.now))
            }
            for (const timer of done) {
                Quickshell.execDetached(["notify-send", "-a", "Timer", "-u", "critical", timer.name, "Time is up"])
                Quickshell.execDetached(["pw-play", "/usr/share/sounds/freedesktop/stereo/complete.oga"])
            }
        }
    }

    FileView {
        id: file
        path: Quickshell.statePath("timers.json")
        blockLoading: true
        printErrors: false

        JsonAdapter {
            id: adapter
            property var timers: []
        }
    }
}
