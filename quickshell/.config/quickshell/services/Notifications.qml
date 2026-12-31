pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Notifications

import qs.modules.state
import qs.services

// Receives desktop notifications. A notification stays in the list until it is
// dismissed, and is also a popup for its first few seconds.
Singleton {
    id: root

    // Set by hand, by a focus mode, or by the daily quiet hours
    property bool doNotDisturb: false
    readonly property bool quietHours: Config.notifications.quiet && Config.within(Time.now, Config.notifications.quietFrom, Config.notifications.quietTo)
    onQuietHoursChanged: doNotDisturb = quietHours
    Component.onCompleted: if (quietHours) doNotDisturb = true

    property int unread: 0
    property var popups: []

    // Arrival times by notification id
    property var times: ({})

    // Hyprland reports each screen share starting and stopping. A screenshot looks
    // like a very short share, so only one that lasts counts.
    property int shares: 0
    property bool sharing: false

    // Newest first, without the snoozed ones. One that woke up counts as new.
    readonly property var all: {
        const away = Object.values(held)
        const age = item => times[item.id] ? times[item.id].getTime() : item.lastGeneration ? 0 : Infinity
        const list = server.trackedNotifications.values.filter(n => !away.includes(n)).reverse()
        return list.map(n => [age(n), n]).sort((a, b) => a[0] === b[0] ? 0 : b[0] - a[0]).map(pair => pair[1])
    }

    // Snoozed: [{ key, id, until, app, icon, entry, title, body, urgent }]. Kept in a file,
    // so that a restart does not lose them.
    readonly property var snoozed: Array.from(adapter.list)
    // The real notifications by key, whose buttons still work. After a restart there are none.
    property var held: ({})

    // One reply at a time. It is kept here, because a card is made again when the list changes.
    property var replying: null
    property string draft: ""

    // [{ app, items }], most recent app first
    readonly property var groups: {
        const byApp = new Map()
        for (const item of all) {
            const app = appName(item)
            if (!byApp.has(app)) {
                byApp.set(app, [])
            }
            byApp.get(app).push(item)
        }
        return Array.from(byApp, ([app, items]) => ({ app: app, items: items }))
    }

    function appName(item) {
        return item.appName || item.desktopEntry || "Unknown app"
    }

    // Apps may send simple HTML even though we do not advertise it
    function plain(text) {
        return text.replace(/<br\s*\/?>/gi, "\n").replace(/<\/?[a-z][^>]*>/gi, "")
            .replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, "\"").replace(/&#39;|&apos;/g, "'").replace(/&amp;/g, "&").trim()
    }

    // Local images only, so a notification cannot make the shell fetch a URL
    function imageOf(item) {
        const image = item.image || ""
        return image.startsWith("/") ? "file://" + image : /^(image|file):\/\//.test(image) ? image : ""
    }

    function iconOf(item) {
        const icon = item.appIcon || ""
        if (/^(file:\/\/|\/)/.test(icon)) {
            return icon.startsWith("/") ? "file://" + icon : icon
        }
        return (icon !== "" && Quickshell.iconPath(icon, true)) || AppIcons.forClass(item.desktopEntry || item.appName)
    }

    function timeOf(item, now) {
        const then = times[item.id]
        if (!then) {
            return ""
        }
        const minutes = Math.floor((now - then) / 60000)
        if (minutes < 1) {
            return "now"
        }
        if (minutes < 60) {
            return minutes + " min"
        }
        return Qt.formatDateTime(then, now.toDateString() === then.toDateString() ? "HH:mm" : "ddd HH:mm")
    }

    function hidePopup(item) {
        popups = popups.filter(p => p !== item)
        if (item.transient) {
            item.expire()
        }
    }

    function activate(item) {
        const action = item.actions.find(a => a.identifier === "default")
        if (action) {
            action.invoke()
        } else {
            item.dismiss()
        }
    }

    function clear(items) {
        items.slice().forEach(item => item.dismiss())
    }

    function show(item) {
        // Urgent ones go first, so others cannot push them out of view
        const critical = p => p.urgency === NotificationUrgency.Critical
        const urgent = popups.filter(critical)
        const rest = popups.filter(p => !critical(p))
        popups = critical(item) ? [item].concat(urgent, rest) : urgent.concat([item], rest)
    }

    // The first few popups. The one being answered stays among them.
    function firstPopups(count) {
        const first = popups.slice(0, count)
        return replying && popups.includes(replying) && !first.includes(replying) ? first.slice(0, count - 1).concat([replying]) : first
    }

    function startReply(item) {
        if (replying !== item) {
            draft = ""
            replying = item
        }
    }

    function stopReply() {
        replying = null
        draft = ""
    }

    function sendReply() {
        const item = replying
        const text = draft.trim()
        if (!item || text === "") {
            return
        }
        stopReply()
        hidePopup(item)
        item.sendInlineReply(text)
    }

    function snooze(item, until) {
        if (until <= Date.now()) {
            return
        }
        if (replying === item) {
            stopReply()
        }
        const key = Date.now() + "-" + item.id
        held = Object.assign({}, held, { [key]: item })
        popups = popups.filter(p => p !== item)
        save(snoozed.concat([{
            key: key, id: item.id, until: until, app: appName(item), icon: item.appIcon || "", entry: item.desktopEntry || "",
            title: item.summary, body: item.body, urgent: item.urgency === NotificationUrgency.Critical
        }]).sort((a, b) => a.until - b.until))
    }

    // Back as a popup. It was asked for, so Do Not Disturb lets it through.
    function wake(key) {
        const entry = snoozed.find(s => s.key === key)
        const item = held[key]
        if (item) {
            times[item.id] = new Date()
            unread += 1
        }
        forget(key)
        if (item) {
            show(item)
        } else if (entry) {
            Quickshell.execDetached(["notify-send", "-a", entry.app, "-n", entry.icon, "-u", entry.urgent ? "critical" : "normal",
                "-h", "string:desktop-entry:" + entry.entry, "-h", "boolean:x-snoozed:true", "--", entry.title, entry.body])
        }
    }

    // Takes away a snoozed one for good
    function dropSnoozed(key) {
        const item = held[key]
        forget(key)
        if (item) {
            item.dismiss()
        }
    }

    function forget(key) {
        const rest = Object.assign({}, held)
        delete rest[key]
        held = rest
        save(snoozed.filter(s => s.key !== key))
    }

    function save(list) {
        adapter.list = list
        file.writeAdapter()
    }

    Timer {
        interval: 5000
        repeat: true
        running: root.snoozed.length > 0
        onTriggered: root.snoozed.filter(s => s.until <= Date.now()).forEach(s => root.wake(s.key))
    }

    FileView {
        id: file
        path: Quickshell.statePath("snoozed.json")
        blockLoading: true
        printErrors: false

        JsonAdapter {
            id: adapter
            property var list: []
        }
    }

    function receive(item) {
        item.tracked = true
        item.closed.connect(() => {
            root.popups = root.popups.filter(p => p !== item)
            delete root.times[item.id]
            if (root.replying === item) {
                root.stopReply()
            }
            // Its app took it back, such as a message read on the phone
            const key = Object.keys(root.held).find(k => root.held[k] === item)
            if (key) {
                root.forget(key)
            }
        })
        if (item.lastGeneration) {
            // Already shown before the shell reloaded
            const entry = snoozed.find(s => s.id === item.id && s.title === item.summary)
            if (entry) {
                held = Object.assign({}, held, { [entry.key]: item })
            }
            return
        }
        times[item.id] = new Date()
        unread += 1

        const critical = item.urgency === NotificationUrgency.Critical
        const silenced = Array.from(Config.notifications.silenced).includes(appName(item))
        if (critical || item.hints["x-snoozed"] || (!sharing && !doNotDisturb && !silenced)) {
            show(item)
        }
        if (all.length > 100) {
            all[all.length - 1].dismiss()
        }
    }

    onDoNotDisturbChanged: {
        if (doNotDisturb) {
            popups = popups.filter(p => p === replying || p.urgency === NotificationUrgency.Critical)
        }
    }

    onSharingChanged: {
        if (sharing) {
            popups = popups.filter(p => p === replying || p.urgency === NotificationUrgency.Critical)
        }
    }

    // Popups are hidden while sharing. Urgent ones wait and appear afterwards.
    onSharesChanged: {
        if (shares === 0) {
            sharing = false
        }
    }

    Timer {
        interval: 1500
        running: root.shares > 0
        onTriggered: root.sharing = true
    }

    NotificationServer {
        id: server
        keepOnReload: true
        actionsSupported: true
        bodySupported: true
        imageSupported: true
        inlineReplySupported: true
        persistenceSupported: true
        onNotification: item => root.receive(item)
    }

    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (event.name === "screencast") {
                root.shares = Math.max(0, root.shares + (event.data.startsWith("1") ? 1 : -1))
            }
        }
    }
}
