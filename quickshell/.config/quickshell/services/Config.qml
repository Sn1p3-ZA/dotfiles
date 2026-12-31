pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// The user's choices, stored in settings.json, which git ignores. Defaults live here, so a missing
// file or key is fine. Looks are read through Styling, which checks them.
// Private values are in Local.
Singleton {
    id: root

    property alias appearance: adapter.appearance
    property alias wallpaper: adapter.wallpaper
    property alias bar: adapter.bar
    property alias menu: adapter.menu
    property alias monitors: adapter.monitors
    property alias sound: adapter.sound
    property alias notifications: adapter.notifications
    property alias focus: adapter.focus
    property alias power: adapter.power
    property alias input: adapter.input
    property alias tablet: adapter.tablet
    property alias apps: adapter.apps
    property alias weather: adapter.weather
    property alias calendar: adapter.calendar
    property alias ai: adapter.ai
    property alias capture: adapter.capture
    property alias news: adapter.news
    property alias shortcuts: adapter.shortcuts

    readonly property var defaults: ({
        appearance: {
            theme: "graphite",  // see modules/theme/Palettes.qml
            looks: {},          // theme to the accent and wallpaper last used with it
            accent: "#6aa84f",
            fontFamily: "IBM Plex Sans",
            fontScale: 1,
            gap: 10,            // between bar, panels, windows and screen edge
            radius: 12,         // bar and panels; smaller parts scale from it
            animationSpeed: 1   // 2 is twice as fast, 0 is off
        },
        wallpaper: {
            source: "own",      // own, time (bright by day, dark by night), bing or nasa (picture of the day)
            brightFrom: "07:00",
            brightTo: "18:00",
            folder: "~/Pictures/Wallpapers",
            shared: "",         // one picture everywhere; empty shows the folder in turn
            perMonitor: {},     // monitor name to picture; wins over shared
            seconds: 30         // between pictures of a slideshow
        },
        bar: {
            showTitle: true,
            showDate: true,
            showMedia: true,
            showTray: true,
            clock24: true,
            order: ["media", "tray", "status"],
            pinnedTray: []      // tray ids that stay visible; empty shows all
        },
        menu: {
            pinned: ["zen", "kitty", "org.kde.dolphin", "discord", "org.mozilla.Thunderbird", "steam"],
            places: ["~", "~/Projects", "~/Downloads", "~/Pictures"]
        },
        monitors: {
            main: "",           // name of the one with the full bar; empty is the first
            workspaces: {},     // monitor name to its numbers; others open where you are
            layouts: {},        // workspace number to scrolling or floating; others tile
            layout: {}          // monitor name to { mode, x, y, scale, vrr }; empty uses monitors.lua
        },
        sound: {
            preset: "flat",     // flat, bass or voice
            limit: 100,         // loudest the volume keys and sliders go, in percent
            hidden: []          // names of devices left out of the lists
        },
        notifications: {
            position: "right",  // left, center or right
            seconds: 6,
            silenced: [],       // apps that go straight to the list
            quiet: false,       // Do Not Disturb every day between these times
            quietFrom: "22:00",
            quietTo: "07:00"
        },
        focus: {
            nightLight: true,
            nightFrom: "21:00",
            nightTo: "07:00",
            nightTemperature: 4500,
            bedtime: false,     // one alert that can be snoozed
            bedtimeAt: "22:30",
            snoozeMinutes: 15,
            morning: true,      // a summary of the day, the first time you are here
            morningFrom: "05:00",
            morningAi: true,    // Claude picks the main stories from the headlines
            autoGaming: true,   // gaming mode while a game is open
            modes: {
                work: { quiet: true, stayAwake: false, nightLight: false, calm: false },
                gaming: { quiet: true, stayAwake: true, nightLight: false, calm: true, noGaps: true, tearing: true },
                drawing: { quiet: true, stayAwake: true, nightLight: false, calm: false },
                sleep: { quiet: true, stayAwake: false, nightLight: true, calm: false }
            }
        },
        power: {                // minutes without input; 0 is never
            dim: 5,
            lock: 10,
            screenOff: 12,
            suspend: 0
        },
        input: {
            layout: "us",
            repeatRate: 25,     // letters per second
            repeatDelay: 600,   // milliseconds before it starts
            sensitivity: 0      // -1 to 1
        },
        tablet: {
            devices: {},        // name to { width, height, output, area, keep, leftHanded, mouse }; see Tablets
            pressureFrom: 0,    // percent of the pen's range where drawing starts
            pressureTo: 100,    // and where it is at its thickest
            eraserAsButton: false
        },
        apps: {
            terminal: "kitty",
            files: "dolphin",
            startup: []         // commands run at login
        },
        weather: {
            fahrenheit: false
        },
        calendar: {
            secondZone: "",     // such as Europe/Amsterdam
            countdowns: false   // days left until something, in the calendar and morning summary
        },
        capture: {
            replay: "games",    // keep the last seconds ready to save: off, games or always
            replaySeconds: 30,
            sound: true,        // what recordings hear: the computer
            mic: false          // and the microphone
        },
        shortcuts: {
            changed: {},        // the keys in keybinds.lua to the keys wanted; empty is off
            apps: []            // [{ id, name, keys }]
        },
        news: {
            ticker: true,       // prices in the bars of the side monitors
            prices: [           // symbols as Yahoo Finance writes them
                { symbol: "EURUSD=X", name: "EUR/USD" },
                { symbol: "GBPUSD=X", name: "GBP/USD" },
                { symbol: "JPY=X", name: "USD/JPY" },
                { symbol: "^STOXX50E", name: "Euro Stoxx 50" },
                { symbol: "^GSPC", name: "S&P 500" },
                { symbol: "^IXIC", name: "Nasdaq" }
            ],
            card: "auto",       // headlines on the wallpaper: a monitor name, auto (a side monitor) or empty
            feeds: [
                { name: "BBC", topic: "World", url: "https://feeds.bbci.co.uk/news/world/rss.xml" },
                { name: "Al Jazeera", topic: "World", url: "https://www.aljazeera.com/xml/rss/all.xml" },
                { name: "Hacker News", topic: "Tech", url: "https://hnrss.org/frontpage" },
                { name: "Ars Technica", topic: "Tech", url: "https://feeds.arstechnica.com/arstechnica/index" },
                { name: "Phoronix", topic: "Linux", url: "https://www.phoronix.com/rss.php" },
                { name: "GamingOnLinux", topic: "Linux", url: "https://www.gamingonlinux.com/article_rss.php" }
            ]
        },
        ai: {
            provider: "claude", // claude (the signed-in Claude Code) or custom
            claudeModel: "sonnet", // opus, sonnet or haiku; always the newest one
            url: "",            // custom: any service that speaks the OpenAI chat format
            model: "",
            prompt: "You are a helpful assistant on a Linux desktop. Answer briefly."
        }
    })

    // Sliders change values many times a second, so writes are gathered
    function save() {
        saver.restart()
    }

    function set(section, key, value) {
        root[section][key] = value
        save()
    }

    function reset(section, keys) {
        for (const key of keys || Object.keys(defaults[section])) {
            root[section][key] = defaults[section][key]
        }
        save()
    }

    // Accepts "6aa84f" or "#6aa84f". Returns "" for anything else.
    function normaliseHex(value) {
        const match = /^#?([0-9a-f]{6})$/i.exec(String(value).trim())
        return match ? "#" + match[1].toLowerCase() : ""
    }

    function setAccent(value) {
        const hex = normaliseHex(value)
        if (hex === "") {
            return false
        }
        set("appearance", "accent", hex)
        return true
    }

    // "HH:MM" as minutes since midnight, or -1
    function minutesOf(time) {
        const match = /^([01]?\d|2[0-3]):([0-5]\d)$/.exec(String(time).trim())
        return match ? Number(match[1]) * 60 + Number(match[2]) : -1
    }

    // Whether a time of day lies in a span that may pass midnight
    function within(now, from, to) {
        const t = now.getHours() * 60 + now.getMinutes()
        const a = minutesOf(from)
        const b = minutesOf(to)
        if (a < 0 || b < 0 || a === b) {
            return false
        }
        return a < b ? t >= a && t < b : t >= a || t < b
    }

    function expandHome(path) {
        return String(path).replace(/^~(?=\/|$)/, Quickshell.env("HOME"))
    }

    Timer {
        id: saver
        interval: 200
        onTriggered: file.writeAdapter()
    }

    FileView {
        id: file
        path: Quickshell.shellPath("settings.json")
        blockLoading: true
        watchChanges: true
        // A newer change is about to be written, so what is on disk is out of date
        onFileChanged: if (!saver.running) reload()

        JsonAdapter {
            id: adapter

            property JsonObject appearance: JsonObject {
                property string theme: root.defaults.appearance.theme
                property var looks: root.defaults.appearance.looks
                property string accent: root.defaults.appearance.accent
                property string fontFamily: root.defaults.appearance.fontFamily
                property real fontScale: root.defaults.appearance.fontScale
                property int gap: root.defaults.appearance.gap
                property int radius: root.defaults.appearance.radius
                property real animationSpeed: root.defaults.appearance.animationSpeed
            }

            property JsonObject wallpaper: JsonObject {
                property string source: root.defaults.wallpaper.source
                property string brightFrom: root.defaults.wallpaper.brightFrom
                property string brightTo: root.defaults.wallpaper.brightTo
                property string folder: root.defaults.wallpaper.folder
                property string shared: root.defaults.wallpaper.shared
                property var perMonitor: root.defaults.wallpaper.perMonitor
                property int seconds: root.defaults.wallpaper.seconds
            }

            property JsonObject bar: JsonObject {
                property bool showTitle: root.defaults.bar.showTitle
                property bool showDate: root.defaults.bar.showDate
                property bool showMedia: root.defaults.bar.showMedia
                property bool showTray: root.defaults.bar.showTray
                property bool clock24: root.defaults.bar.clock24
                property var order: root.defaults.bar.order
                property var pinnedTray: root.defaults.bar.pinnedTray
            }

            property JsonObject menu: JsonObject {
                property var pinned: root.defaults.menu.pinned
                property var places: root.defaults.menu.places
            }

            property JsonObject monitors: JsonObject {
                property string main: root.defaults.monitors.main
                property var workspaces: root.defaults.monitors.workspaces
                property var layouts: root.defaults.monitors.layouts
                property var layout: root.defaults.monitors.layout
            }

            property JsonObject sound: JsonObject {
                property string preset: root.defaults.sound.preset
                property int limit: root.defaults.sound.limit
                property var hidden: root.defaults.sound.hidden
            }

            property JsonObject notifications: JsonObject {
                property string position: root.defaults.notifications.position
                property int seconds: root.defaults.notifications.seconds
                property var silenced: root.defaults.notifications.silenced
                property bool quiet: root.defaults.notifications.quiet
                property string quietFrom: root.defaults.notifications.quietFrom
                property string quietTo: root.defaults.notifications.quietTo
            }

            property JsonObject focus: JsonObject {
                property bool nightLight: root.defaults.focus.nightLight
                property string nightFrom: root.defaults.focus.nightFrom
                property string nightTo: root.defaults.focus.nightTo
                property int nightTemperature: root.defaults.focus.nightTemperature
                property bool bedtime: root.defaults.focus.bedtime
                property string bedtimeAt: root.defaults.focus.bedtimeAt
                property int snoozeMinutes: root.defaults.focus.snoozeMinutes
                property bool morning: root.defaults.focus.morning
                property string morningFrom: root.defaults.focus.morningFrom
                property bool morningAi: root.defaults.focus.morningAi
                property bool autoGaming: root.defaults.focus.autoGaming
                property var modes: root.defaults.focus.modes
            }

            property JsonObject power: JsonObject {
                property int dim: root.defaults.power.dim
                property int lock: root.defaults.power.lock
                property int screenOff: root.defaults.power.screenOff
                property int suspend: root.defaults.power.suspend
            }

            property JsonObject input: JsonObject {
                property string layout: root.defaults.input.layout
                property int repeatRate: root.defaults.input.repeatRate
                property int repeatDelay: root.defaults.input.repeatDelay
                property real sensitivity: root.defaults.input.sensitivity
            }

            property JsonObject tablet: JsonObject {
                property var devices: root.defaults.tablet.devices
                property int pressureFrom: root.defaults.tablet.pressureFrom
                property int pressureTo: root.defaults.tablet.pressureTo
                property bool eraserAsButton: root.defaults.tablet.eraserAsButton
            }

            property JsonObject apps: JsonObject {
                property string terminal: root.defaults.apps.terminal
                property string files: root.defaults.apps.files
                property var startup: root.defaults.apps.startup
            }

            property JsonObject weather: JsonObject {
                property bool fahrenheit: root.defaults.weather.fahrenheit
            }

            property JsonObject calendar: JsonObject {
                property string secondZone: root.defaults.calendar.secondZone
                property bool countdowns: root.defaults.calendar.countdowns
            }

            property JsonObject capture: JsonObject {
                property string replay: root.defaults.capture.replay
                property int replaySeconds: root.defaults.capture.replaySeconds
                property bool sound: root.defaults.capture.sound
                property bool mic: root.defaults.capture.mic
            }

            property JsonObject shortcuts: JsonObject {
                property var changed: root.defaults.shortcuts.changed
                property var apps: root.defaults.shortcuts.apps
            }

            property JsonObject news: JsonObject {
                property bool ticker: root.defaults.news.ticker
                property var prices: root.defaults.news.prices
                property string card: root.defaults.news.card
                property var feeds: root.defaults.news.feeds
            }

            property JsonObject ai: JsonObject {
                property string provider: root.defaults.ai.provider
                property string claudeModel: root.defaults.ai.claudeModel
                property string url: root.defaults.ai.url
                property string model: root.defaults.ai.model
                property string prompt: root.defaults.ai.prompt
            }
        }
    }
}
