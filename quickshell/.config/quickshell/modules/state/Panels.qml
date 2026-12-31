pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland

// Which panel is open, and on which monitor. Only one can be open at a time.
Singleton {
    id: root

    readonly property var names: ["home", "calendar", "system", "chat", "notes", "news", "power", "capture", "keys", "commands"]
    readonly property var pages: ["wifi", "bluetooth", "phones", "cloud", "vpn", "sound", "notifications", "brightness", "focus", "load"]

    property string current: ""
    property var screen: null

    // Which part of the right menu to show; "" is its first page. For the power menu,
    // the action to start on.
    property string page: ""

    // Set while current is "tray"
    property var trayMenu: null
    property real trayX: 0

    // Set while current is "window"
    property string windowAddress: ""
    property real windowX: 0

    // Opens the workspace overview without Alt being held
    signal overviewRequested
    signal overviewDismissed

    // A few words at the bottom of the screen for a moment, after a shortcut
    signal said(string icon, string text)

    function say(icon, text) {
        said(icon, text)
    }

    // The Settings window, and which of its pages to show
    property bool settingsOpen: false
    property string settingsPage: "appearance"
    readonly property var settingsPages: [
        { key: "appearance", name: "Appearance", icon: "palette", words: "accent colour font size corner radius gaps animation speed theme" },
        { key: "wallpaper", name: "Wallpaper", icon: "image", words: "background picture slideshow bing nasa day night time" },
        { key: "bar", name: "Bar", icon: "panel-top", words: "clock date title tray icons media order" },
        { key: "displays", name: "Displays", icon: "monitor", words: "resolution refresh rate position scale vrr main screen brightness" },
        { key: "workspaces", name: "Workspaces", icon: "layout-grid", words: "numbers monitor" },
        { key: "sound", name: "Sound", icon: "volume-2", words: "speaker microphone volume limit device output input" },
        { key: "network", name: "Network", icon: "wifi", words: "wi-fi wired ethernet vpn tailscale netbird zerotier address" },
        { key: "bluetooth", name: "Bluetooth", icon: "bluetooth", words: "pair headset device" },
        { key: "phones", name: "Phones and tablets", icon: "smartphone", words: "kde connect android pair ring files clipboard battery" },
        { key: "cloud", name: "Cloud storage", icon: "cloud", words: "google drive onedrive dropbox nextcloud webdav sftp s3 rclone sync files account" },
        { key: "notifications", name: "Notifications", icon: "bell", words: "do not disturb quiet popup duration position silence" },
        { key: "focus", name: "Focus and bedtime", icon: "moon", words: "night light warmth work gaming drawing sleep alert snooze morning summary" },
        { key: "power", name: "Power and idle", icon: "power", words: "dim lock screen off suspend sleep" },
        { key: "input", name: "Input", icon: "keyboard", words: "keyboard layout repeat mouse speed" },
        { key: "tablet", name: "Drawing tablet", icon: "pencil", words: "pen stylus wacom huion xp-pen pressure area monitor left-handed" },
        { key: "shortcuts", name: "Shortcuts", icon: "square-terminal", words: "keys keybinds app hotkey change" },
        { key: "apps", name: "Default apps", icon: "app-window", words: "browser terminal files startup login pinned places" },
        { key: "webapps", name: "Web apps", icon: "globe", words: "website site chromium add install shortcut" },
        { key: "services", name: "Weather and AI", icon: "cloud-sun", words: "location town units chat model key countdown days" },
        { key: "news", name: "News and prices", icon: "newspaper", words: "ticker headlines feeds rss currency rand dollar shares stocks index market wallpaper widget" },
        { key: "about", name: "About", icon: "info", words: "version system updates logs" }
    ]

    function openSettings(onPage) {
        close()
        if (onPage) {
            settingsPage = onPage
        }
        settingsOpen = true
    }

    function focusedScreen() {
        const name = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""
        return Quickshell.screens.find(s => s.name === name) || Quickshell.screens[0]
    }

    function open(name, onScreen, onPage) {
        screen = onScreen || focusedScreen()
        page = onPage || ""
        current = name
    }

    function toggle(name, onScreen, onPage) {
        const target = onScreen || focusedScreen()
        if (current === name && screen === target && page === (onPage || "")) {
            close()
        } else {
            open(name, target, onPage)
        }
    }

    function openTray(menu, x, onScreen) {
        close()
        trayMenu = menu
        trayX = x
        open("tray", onScreen)
    }

    function openWindowMenu(address, x, onScreen) {
        close()
        windowAddress = address
        windowX = x
        open("window", onScreen)
    }

    function close() {
        current = ""
    }
}
