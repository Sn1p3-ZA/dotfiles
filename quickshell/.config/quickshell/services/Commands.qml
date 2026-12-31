pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.modules.state
import qs.modules.theme
import qs.services

// Everything the command menu can do. "bind" is the description of the same action in
// keybinds.lua, to show its keys. "words" are other words to find it by.
Singleton {
    id: root

    property var recent: [] // names of the last few, newest first

    readonly property var all: [
        { group: "Open", name: "Apps", icon: "search", words: "launcher wofi start run", bind: "Open: Apps", run: () => Apps.openLauncher() },
        { group: "Open", name: "Terminal", icon: "square-terminal", words: "kitty shell console", bind: "Open: Terminal", run: () => Quickshell.execDetached([Config.apps.terminal]) },
        { group: "Open", name: "Files", icon: "files", words: "dolphin folders", bind: "Open: Files", run: () => Quickshell.execDetached([Config.apps.files]) },
        { group: "Open", name: "Calendar", icon: "calendar", words: "date month weather timer", bind: "Open: Calendar", run: () => Panels.open("calendar") },
        { group: "Open", name: "Notifications", icon: "bell", words: "", bind: "Open: Notifications", run: () => Panels.open("system", null, "notifications") },
        { group: "Open", name: "AI chat", icon: "message-square", words: "claude ask", bind: "Open: AI chat", run: () => Panels.open("chat") },
        { group: "Open", name: "Notes", icon: "sticky-note", words: "reminder remind write", bind: "Open: Notes", run: () => Panels.open("notes") },
        { group: "Open", name: "News", icon: "newspaper", words: "headlines feeds rss", bind: "Open: News", run: () => Panels.open("news") },
        { group: "Open", name: "Morning summary", icon: "sunrise", words: "today day briefing weather reminders news", run: () => Morning.show() },
        { group: "Open", name: "Shortcuts", icon: "keyboard", words: "keys keybinds cheat sheet help", bind: "Open: This list", run: () => Panels.open("keys") },
        { group: "Open", name: "Workspaces", icon: "layout-grid", words: "overview windows", bind: "Workspaces: Show all", run: () => Panels.overviewRequested() },
        { group: "Open", name: "Settings", icon: "settings", words: "preferences options", bind: "Open: Settings", run: () => Panels.openSettings() },

        { group: "Switch", name: "Do Not Disturb", icon: "bell-off", words: "quiet silence notifications dnd", on: Notifications.doNotDisturb, run: () => Notifications.doNotDisturb = !Notifications.doNotDisturb },
        { group: "Switch", name: "Night light", icon: "moon", words: "warm blue screen", on: Comfort.nightLight, run: () => Comfort.setNightLight(!Comfort.nightLight) },
        { group: "Switch", name: "Stay awake", icon: "coffee", words: "caffeine idle sleep lock", on: Comfort.stayAwake, run: () => Comfort.stayAwake = !Comfort.stayAwake },
        { group: "Switch", name: "Price ticker", icon: "trending-up", words: "currency rand dollar shares stocks market", on: Config.news.ticker, run: () => Config.set("news", "ticker", !Config.news.ticker) },
        { group: "Switch", name: "Mute sound", icon: "volume-x", words: "silent speakers volume unmute", on: Audio.muted, run: () => Audio.toggleMute() },
        { group: "Switch", name: "Next sound output", icon: "headphones", words: "speakers headphones audio device", bind: "Sound: Next output", run: () => Audio.nextSink() },
        { group: "Switch", name: "This app louder", icon: "volume-2", words: "sound volume focused window up", bind: "Sound: This app louder", run: () => Audio.nudgeApp(0.1) },
        { group: "Switch", name: "This app quieter", icon: "volume-1", words: "sound volume focused window down", bind: "Sound: This app quieter", run: () => Audio.nudgeApp(-0.1) },
        { group: "Switch", name: "Microphone in recordings", icon: "mic", words: "voice record sound capture", on: Config.capture.mic, run: () => Config.set("capture", "mic", !Config.capture.mic) },
        { group: "Switch", name: "Computer sound in recordings", icon: "volume-2", words: "record audio capture", on: Config.capture.sound, run: () => Config.set("capture", "sound", !Config.capture.sound) },
        { group: "Switch", name: "Mute microphone", icon: "mic-off", words: "mic unmute", on: Audio.micMuted, run: () => Audio.toggleMicMute() },
        { group: "Switch", name: "Tablet to the next monitor", icon: "pencil", words: "drawing pen wacom screen", bind: "Tablet: Next monitor", run: () => Tablets.next() }
    ].concat(SoundPreset.all.map(preset => ({
        group: "Sound preset", name: preset.name, icon: "sliders-horizontal", words: "equalizer equaliser eq audio music", on: SoundPreset.current === preset.key, run: () => SoundPreset.choose(preset.key)
    })), Focus.names.map(mode => ({
        group: "Switch", name: Focus.titleOf(mode) + " mode", icon: Focus.icons[mode], words: "focus",
        on: Focus.active === mode, run: () => Focus.setMode(Focus.active === mode ? "" : mode)
    })), !MprisPlayer.hasPlayer ? [] : [
        { group: "Media", name: MprisPlayer.isPlaying ? "Pause" : "Play", icon: MprisPlayer.isPlaying ? "pause" : "play", words: "music song video", run: () => MprisPlayer.togglePlaying() },
        { group: "Media", name: "Next track", icon: "skip-forward", words: "music song skip", run: () => MprisPlayer.next() },
        { group: "Media", name: "Previous track", icon: "skip-back", words: "music song", run: () => MprisPlayer.previous() }
    ], [
        { group: "Capture", name: "Screenshot of a region", icon: "crop", words: "picture area", bind: "Capture: Screenshot of a region", run: () => Capture.run("region") },
        { group: "Capture", name: "Screenshot of a window", icon: "app-window", words: "picture", run: () => Capture.run("window") },
        { group: "Capture", name: "Screenshot of the screen", icon: "monitor", words: "picture full", run: () => Capture.run("screen") },
        { group: "Capture", name: "Copy text from the screen", icon: "scan-text", words: "ocr read", bind: "Capture: Copy text from the screen", run: () => Capture.run("text") }
    ], Capture.recording ? [
        { group: "Capture", name: "Stop recording", icon: "circle-stop", words: "video", bind: "Capture: Start or stop recording", run: () => Capture.stop() }
    ] : [
        { group: "Capture", name: "Record a region", icon: "scan", words: "video screen", bind: "Capture: Start or stop recording", run: () => Capture.run("record-region") },
        { group: "Capture", name: "Record the screen", icon: "video", words: "video", run: () => Capture.run("record-screen") }
    ], [
        { group: "Capture", name: "Read a QR code", icon: "qr-code", words: "barcode scan link", bind: "Capture: Read a QR code", run: () => Capture.run("qr") },
        { group: "Capture", name: "Save the last moments", icon: "history", words: "instant replay clip shadowplay game seconds", bind: "Capture: Save the last moments", run: () => Capture.saveReplay() },
        { group: "Capture", name: "Clipboard history", icon: "clipboard", words: "paste copied", bind: "Capture: Clipboard history", run: () => Capture.run("clipboard") },
        { group: "Capture", name: "Pick a colour", icon: "pipette", words: "color hex", bind: "Capture: Pick a colour", run: () => Capture.run("colour") },
        { group: "Capture", name: "Emoji", icon: "smile", words: "smiley symbol", bind: "Capture: Emoji", run: () => Capture.run("emoji") },

        { group: "Right menu", name: "Wi-Fi", icon: "wifi", words: "network internet", run: () => Panels.open("system", null, "wifi") },
        { group: "Right menu", name: "Bluetooth", icon: "bluetooth", words: "headset pair", run: () => Panels.open("system", null, "bluetooth") },
        { group: "Right menu", name: "VPN", icon: "shield", words: "tailscale netbird zerotier", run: () => Panels.open("system", null, "vpn") },
        { group: "Right menu", name: "Phones and tablets", icon: "smartphone", words: "ring send file kde connect", run: () => Panels.open("system", null, "phones") },
        { group: "Right menu", name: "Cloud storage", icon: "cloud", words: "google drive onedrive dropbox nextcloud files", run: () => Panels.open("system", null, "cloud") },
        { group: "Right menu", name: "Sound", icon: "volume-2", words: "output headphones speakers volume", run: () => Panels.open("system", null, "sound") },
        { group: "Right menu", name: "Brightness", icon: "sun", words: "monitors", run: () => Panels.open("system", null, "brightness") },
        { group: "Right menu", name: "System load", icon: "cpu", words: "processor memory graphics gpu ram monitor", run: () => Panels.open("system", null, "load") },
        { group: "Right menu", name: "Clear notifications", icon: "trash", words: "dismiss remove", run: () => Notifications.clear(Notifications.all) },

        { group: "System", name: "Update everything", icon: "download", words: "upgrade packages pacman aur flatpak", run: () => Health.runInTerminal("update-system") },
        { group: "System", name: "Undo an update", icon: "history", words: "rollback snapshot restore go back btrfs", run: () => Health.runInTerminal("rollback-system") },
        { group: "System", name: "Read the Arch news", icon: "file-text", words: "updates", run: () => Quickshell.execDetached(["xdg-open", "https://archlinux.org/news/"]) },
        { group: "System", name: "Check the desktop", icon: "wrench", words: "doctor health problems repair", run: () => Health.runInTerminal("desktop-doctor") },
        { group: "System", name: "Remove old downloads", icon: "hard-drive", words: "clean caches disk space", run: () => Health.runInTerminal("clean-caches") },
        { group: "System", name: "Restart the shell", icon: "refresh-cw", words: "reload quickshell bar", run: () => Quickshell.reload(true) },
        { group: "System", name: "Reload Hyprland", icon: "refresh-cw", words: "config keybinds", run: () => Quickshell.execDetached(["hyprctl", "reload"]) },
        { group: "System", name: "Open the config folder", icon: "folder", words: "dotfiles quickshell", run: () => Apps.openFolder(Quickshell.shellPath(".")) }
    ], Layouts.names.map(layout => ({
        group: "Workspace", name: layout.charAt(0).toUpperCase() + layout.slice(1), icon: Layouts.icons[layout], words: "layout windows arrange",
        on: Layouts.current === layout, bind: "", run: () => Layouts.choose(layout)
    })), Palettes.all.map(theme => ({
        group: "Theme", name: theme.name, icon: "palette", words: "colours colors look", on: Palettes.current.key === theme.key, run: () => Palettes.choose(theme.key)
    })), own, Session.actions.map(action => ({
        group: "Session", name: action.name + (action.confirm ? "…" : ""), icon: action.icon, words: "power reboot turn off exit sleep",
        bind: action.key === "lock" ? "Session: Lock" : "",
        // The power menu asks, and says what would be cut off
        run: () => action.confirm ? Panels.open("power", null, action.key) : Session.run(action.key)
    })), Array.from(Config.menu.places).map(place => ({
        group: "Places", name: place === "~" ? "Home" : place.replace(/\/+$/, "").split("/").pop(), icon: "folder", words: "folder files " + place,
        run: () => Apps.openFolder(place)
    })), Cloud.all.map(account => ({
        group: "Cloud", name: account.name, icon: "cloud", words: "folder files storage " + (Cloud.typeNames[account.type] || account.type),
        run: () => Cloud.open(account)
    })), Cloud.library.map(item => ({
        group: "Cloud", name: item.kind + " everywhere", icon: item.kind === "Pictures" ? "image" : "folder", words: "photos images folder files storage together combined", run: () => Apps.openFolder(item.path)
    })), Games.all.map(game => ({
        group: "Game", name: game.name, icon: "gamepad-2", words: "steam play start", hint: Games.played(game), run: () => Games.start(game)
    })), Panels.settingsPages.map(page => ({
        group: "Settings", name: page.name, icon: page.icon, words: "settings " + page.words, run: () => Panels.openSettings(page.key)
    })))

    // Commands of your own, from commands.json. "run" is a shell command; "terminal": true
    // shows what it prints. "words" and "icon" (a name from assets/icons) are optional.
    property string problem: ""
    property var own: []

    function readOwn(text) {
        try {
            const read = text.trim() === "" ? [] : JSON.parse(text)
            if (!Array.isArray(read) || read.some(c => !c || typeof c.name !== "string" || typeof c.run !== "string")) {
                throw new Error("each command needs a name and a run")
            }
            own = read.map(c => ({
                group: "Yours", name: c.name, icon: /^[a-z0-9-]+$/.test(c.icon || "") ? c.icon : "square-terminal", words: String(c.words || ""),
                run: () => Quickshell.execDetached(c.terminal === true
                    ? [Config.apps.terminal, "sh", "-c", 'PATH="$HOME/.local/bin:$PATH"; eval "$0"; printf "\\nPress Enter to close"; read -r _', c.run]
                    : ["sh", "-c", 'PATH="$HOME/.local/bin:$PATH"; eval "$0"', c.run])
            }))
            problem = ""
        } catch (error) {
            problem = "commands.json could not be read: " + error.message
        }
    }

    // The file is only read when something asks for it
    Component.onCompleted: ownFile.text()

    FileView {
        id: ownFile
        path: Quickshell.shellPath("commands.json")
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.readOwn(text())
        onLoadFailed: root.own = []
    }

    // Names can appear twice, such as Bluetooth in the right menu and in Settings
    function idOf(command) {
        return command.group + ": " + command.name
    }

    function keysOf(command) {
        if (!command.bind) {
            return ""
        }
        const [group, text] = command.bind.split(": ")
        const found = Shortcuts.groups.find(g => g.name === group)
        const item = found ? found.items.find(i => i.text === text) : null
        return item ? item.keys : ""
    }

    // The best matches first. Without words: the last few used, then the rest.
    function find(text) {
        const wanted = text.trim().toLowerCase().split(/\s+/).filter(w => w)
        const used = c => {
            const place = recent.indexOf(idOf(c))
            return place < 0 ? recent.length : place
        }
        const rank = c => {
            const name = c.name.toLowerCase()
            if (wanted.length === 0) {
                return 0
            }
            if (name.startsWith(wanted.join(" "))) {
                return 0
            }
            if (wanted.every(w => (" " + name).includes(" " + w))) {
                return 1
            }
            return wanted.every(w => name.includes(w)) ? 2 : 3
        }
        return all.map((command, index) => ({ command: command, index: index, rank: rank(command), used: used(command) }))
            .filter(e => {
                const hay = `${e.command.name} ${e.command.group} ${e.command.words}`.toLowerCase()
                return wanted.every(w => hay.includes(w))
            })
            .sort((a, b) => a.rank - b.rank || a.used - b.used || a.index - b.index).map(e => e.command)
    }

    function run(command) {
        const id = idOf(command)
        recent = [id].concat(recent.filter(r => r !== id)).slice(0, 5)
        Panels.close()
        command.run()
    }
}
