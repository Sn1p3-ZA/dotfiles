pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.modules.state
import qs.services
import "when.js" as When

// Days left until something. Kept outside this repo, like the notes.
Singleton {
    id: root

    property var all: [] // [{ id, name, date }], date as 2027-01-12
    property bool loaded: false

    readonly property var list: all.map(c => Object.assign({ days: daysTo(c.date) }, c))
        .filter(c => c.days >= 0).sort((a, b) => a.days - b.days)

    function daysTo(date) {
        const [year, month, day] = date.split("-").map(Number)
        const today = Date.UTC(Time.now.getFullYear(), Time.now.getMonth(), Time.now.getDate())
        return Math.round((Date.UTC(year, month - 1, day) - today) / 86400000)
    }

    function describe(countdown) {
        return countdown.days === 0 ? "Today" : countdown.days === 1 ? "Tomorrow" : countdown.days + " days"
    }

    // "Holiday 12 jan" or "12 jan holiday": the longest piece at either end that reads as
    // a day is the date, the rest the name. Returns false when there is no date or name.
    function add(text) {
        const words = text.trim().split(/\s+/)
        for (let size = Math.min(5, words.length - 1); size > 0; size--) {
            for (const last of [true, false]) {
                const piece = last ? words.slice(-size) : words.slice(0, size)
                const name = (last ? words.slice(0, -size) : words.slice(size)).join(" ").replace(/\s+(on|at)$|[,:]$/i, "")
                // A lone number would be read as an hour
                const time = /[a-z]|\d-\d/i.test(piece.join(" ")) ? When.parse(piece.join(" "), Time.now) : 0
                if (time > 0 && name !== "") {
                    const id = Date.now().toString(36)
                    store(all.filter(c => daysTo(c.date) >= 0).concat([{ id: id, name: name, date: Qt.formatDate(new Date(time), "yyyy-MM-dd") }]))
                    return true
                }
            }
        }
        return false
    }

    function remove(id) {
        store(all.filter(c => c.id !== id))
    }

    function store(next) {
        if (loaded) {
            all = next
            file.setText(JSON.stringify(next, null, 2) + "\n")
        }
    }

    Component.onCompleted: file.text()

    FileView {
        id: file
        path: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/countdowns.json"
        blockLoading: true
        printErrors: false
        onLoaded: {
            try {
                root.all = JSON.parse(text()).filter(c => c && typeof c.name === "string" && /^\d{4}-\d\d-\d\d$/.test(c.date))
                root.loaded = true
            } catch (error) {
                console.warn("countdowns.json could not be read, so it is left alone")
            }
        }
        onLoadFailed: error => root.loaded = error === FileViewError.FileNotFound
    }
}
