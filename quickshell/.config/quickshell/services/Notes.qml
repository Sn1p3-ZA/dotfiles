pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.modules.state
import qs.services
import "when.js" as When

// Notes, each with an optional reminder. Kept outside this repo, because they are
// private. A reminder stays due until it is dealt with, also across a restart.
Singleton {
    id: root

    property var list: [] // [{ id, text, pinned, due }], newest first; due 0 is no reminder
    property string problem: ""
    property bool loaded: false // nothing is written before the file has been read

    // What is being typed, so that closing the panel does not lose it
    property string draft: ""
    property double draftDue: 0

    property var removed: null // { note, index }, for Undo

    // Time.now moves once a minute
    readonly property var ringing: list.filter(n => n.due > 0 && n.due <= Time.now.getTime()).sort((a, b) => a.due - b.due)

    // Ids in the order to show: due now, pinned, the rest
    function find(words) {
        const wanted = words.toLowerCase().split(/\s+/).filter(w => w)
        const rank = n => ringing.includes(n) ? 0 : n.pinned ? 1 : 2
        return list.filter(n => wanted.every(w => n.text.toLowerCase().includes(w)))
            .map((note, index) => ({ note: note, index: index }))
            .sort((a, b) => rank(a.note) - rank(b.note) || a.index - b.index).map(e => e.note.id)
    }

    function byId(id) {
        return list.find(n => n.id === id) || null
    }

    function add(text, due) {
        if (text.trim() === "" || !loaded) {
            return false
        }
        const id = Date.now().toString(36) + Math.random().toString(36).slice(2, 6)
        store([{ id: id, text: text.trim(), pinned: false, due: due || 0 }].concat(list))
        return true
    }

    // Typing changes a note many times a second, so these writes are gathered
    function edit(id, text) {
        list = list.map(n => n.id === id ? Object.assign({}, n, { text: text }) : n)
        saver.restart()
    }

    function change(id, values) {
        store(list.map(n => n.id === id ? Object.assign({}, n, values) : n))
    }

    function remove(id) {
        const index = list.findIndex(n => n.id === id)
        if (index >= 0) {
            removed = { note: list[index], index: index }
            store(list.filter(n => n.id !== id))
        }
    }

    function undo() {
        if (removed) {
            const next = list.slice()
            next.splice(removed.index, 0, removed.note)
            removed = null
            store(next)
        }
    }

    function store(next) {
        list = next
        write()
    }

    // Milliseconds, or 0 when it is not understood
    function parse(text) {
        return When.parse(text, new Date())
    }

    function describe(due) {
        const then = new Date(due)
        const day = d => new Date(d.getFullYear(), d.getMonth(), d.getDate()).getTime()
        const days = Math.round((day(then) - day(Time.now)) / 86400000)
        const name = days === 0 ? "Today" : days === 1 ? "Tomorrow" : days === -1 ? "Yesterday"
            : Qt.formatDateTime(then, then.getFullYear() === Time.now.getFullYear() ? "ddd d MMM" : "ddd d MMM yyyy")
        return name + " " + Qt.formatDateTime(then, Config.bar.clock24 ? "HH:mm" : "h:mm AP")
    }

    // A sound for one that falls due now. Those missed while the computer was off
    // only appear.
    property var heard: []
    onRingingChanged: {
        const fresh = ringing.filter(n => !heard.includes(n.id + n.due))
        heard = ringing.map(n => n.id + n.due)
        if (fresh.some(n => Date.now() - n.due < 90000)) {
            Quickshell.execDetached(["pw-play", "/usr/share/sounds/freedesktop/stereo/complete.oga"])
        }
    }

    Timer {
        id: saver
        interval: 500
        onTriggered: root.write()
    }

    function write() {
        saver.stop()
        if (loaded) {
            file.setText(JSON.stringify(list, null, 2) + "\n")
        }
    }

    // The file is only read when something asks for it
    Component.onCompleted: file.text()

    FileView {
        id: file

        readonly property string folder: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/notes"

        path: folder + "/notes.json"
        blockLoading: true
        blockWrites: true
        printErrors: false

        // A file that cannot be read is never written over
        onLoaded: {
            try {
                const read = JSON.parse(text())
                if (!Array.isArray(read) || read.some(n => !n || typeof n.id !== "string" || typeof n.text !== "string")) {
                    throw new Error("not a list of notes")
                }
                root.list = read.map(n => ({ id: n.id, text: n.text, pinned: n.pinned === true, due: Number(n.due) || 0 }))
                root.loaded = true
            } catch (error) {
                root.problem = "Could not read " + path + ". Nothing will be saved until it is repaired."
            }
        }
        onLoadFailed: error => {
            if (error !== FileViewError.FileNotFound) {
                root.problem = "Could not open " + path + ". Nothing will be saved."
            } else {
                root.loaded = true
                // Only the user may look inside
                Quickshell.execDetached(["mkdir", "-p", "-m", "700", folder])
            }
        }
        onSaveFailed: root.problem = "Could not save to " + path
    }
}
