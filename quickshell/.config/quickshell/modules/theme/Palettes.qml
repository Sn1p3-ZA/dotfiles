pragma Singleton

import QtQuick
import Quickshell

import qs.services

// The themes. Each is a set of dark surfaces, text and status colours, an accent to
// start with, and the 16 terminal colours (none keeps Kitty's own). To add one, copy an
// entry; the rest of the desktop follows through Styling and templates/.
Singleton {
    id: root

    readonly property var all: [
        {
            key: "graphite", name: "Graphite", accent: "#6aa84f",
            background: "#141414", panel: "#1b1b1b", card: "#242424", raised: "#2e2e2e", button: "#3b3b3b",
            text: "#f0f0f0", textSecondary: "#c8c8c8", textMuted: "#9a9a9a",
            danger: "#c45c5c", warning: "#c9a227", success: "#6aa84f", info: "#8ab4f8",
            terminal: []
        },
        {
            key: "nord", name: "Nord", accent: "#88c0d0",
            background: "#242933", panel: "#2e3440", card: "#3b4252", raised: "#434c5e", button: "#4c566a",
            text: "#eceff4", textSecondary: "#d8dee9", textMuted: "#b1bacb",
            danger: "#d57780", warning: "#ebcb8b", success: "#a3be8c", info: "#8fb3d9",
            terminal: ["#3b4252", "#bf616a", "#a3be8c", "#ebcb8b", "#81a1c1", "#b48ead", "#88c0d0", "#e5e9f0", "#596377", "#bf616a", "#a3be8c", "#ebcb8b", "#81a1c1", "#b48ead", "#8fbcbb", "#eceff4"]
        },
        {
            key: "catppuccin", name: "Catppuccin", accent: "#cba6f7",
            background: "#181825", panel: "#1e1e2e", card: "#313244", raised: "#45475a", button: "#585b70",
            text: "#cdd6f4", textSecondary: "#bac2de", textMuted: "#a6adc8",
            danger: "#f38ba8", warning: "#f9e2af", success: "#a6e3a1", info: "#89b4fa",
            terminal: ["#45475a", "#f38ba8", "#a6e3a1", "#f9e2af", "#89b4fa", "#f5c2e7", "#94e2d5", "#bac2de", "#585b70", "#f38ba8", "#a6e3a1", "#f9e2af", "#89b4fa", "#f5c2e7", "#94e2d5", "#a6adc8"]
        },
        {
            key: "gruvbox", name: "Gruvbox", accent: "#fe8019",
            background: "#1d2021", panel: "#282828", card: "#3c3836", raised: "#504945", button: "#665c54",
            text: "#ebdbb2", textSecondary: "#d5c4a1", textMuted: "#bdae93",
            danger: "#fb4934", warning: "#fabd2f", success: "#b8bb26", info: "#83a598",
            terminal: ["#282828", "#cc241d", "#98971a", "#d79921", "#458588", "#b16286", "#689d6a", "#a89984", "#928374", "#fb4934", "#b8bb26", "#fabd2f", "#83a598", "#d3869b", "#8ec07c", "#ebdbb2"]
        },
        {
            key: "tokyo-night", name: "Tokyo Night", accent: "#7aa2f7",
            background: "#16161e", panel: "#1a1b26", card: "#24283b", raised: "#2f354e", button: "#414868",
            text: "#c0caf5", textSecondary: "#a9b1d6", textMuted: "#8f98c2",
            danger: "#f7768e", warning: "#e0af68", success: "#9ece6a", info: "#7dcfff",
            terminal: ["#15161e", "#f7768e", "#9ece6a", "#e0af68", "#7aa2f7", "#bb9af7", "#7dcfff", "#a9b1d6", "#414868", "#f7768e", "#9ece6a", "#e0af68", "#7aa2f7", "#bb9af7", "#7dcfff", "#c0caf5"]
        },
        {
            key: "rose-pine", name: "Rosé Pine", accent: "#ebbcba",
            background: "#191724", panel: "#1f1d2e", card: "#26233a", raised: "#403d52", button: "#524f67",
            text: "#e0def4", textSecondary: "#c9c5de", textMuted: "#9a96b5",
            danger: "#eb6f92", warning: "#f6c177", success: "#95b1ac", info: "#9ccfd8",
            terminal: ["#26233a", "#eb6f92", "#31748f", "#f6c177", "#9ccfd8", "#c4a7e7", "#ebbcba", "#e0def4", "#6e6a86", "#eb6f92", "#31748f", "#f6c177", "#9ccfd8", "#c4a7e7", "#ebbcba", "#e0def4"]
        },
        {
            key: "everforest", name: "Everforest", accent: "#a7c080",
            background: "#1e2326", panel: "#272e33", card: "#2e383c", raised: "#374145", button: "#495156",
            text: "#d3c6aa", textSecondary: "#c3b89f", textMuted: "#9da9a0",
            danger: "#e67e80", warning: "#dbbc7f", success: "#83c092", info: "#7fbbb3",
            terminal: ["#414b50", "#e67e80", "#a7c080", "#dbbc7f", "#7fbbb3", "#d699b6", "#83c092", "#d3c6aa", "#7a8478", "#e67e80", "#a7c080", "#dbbc7f", "#7fbbb3", "#d699b6", "#83c092", "#d3c6aa"]
        },
        {
            key: "kanagawa", name: "Kanagawa", accent: "#7e9cd8",
            background: "#16161d", panel: "#1f1f28", card: "#2a2a37", raised: "#363646", button: "#54546d",
            text: "#dcd7ba", textSecondary: "#c8c093", textMuted: "#a19f8f",
            danger: "#e46876", warning: "#e6c384", success: "#98bb6c", info: "#7fb4ca",
            terminal: ["#16161d", "#c34043", "#76946a", "#c0a36e", "#7e9cd8", "#957fb8", "#6a9589", "#c8c093", "#727169", "#e82424", "#98bb6c", "#e6c384", "#7fb4ca", "#938aa9", "#7aa89f", "#dcd7ba"]
        }
    ]

    readonly property var current: all.find(t => t.key === Config.appearance.theme) || all[0]

    // Each theme keeps the accent and wallpaper that were last used with it. The first
    // time, it comes with its own accent and leaves the wallpaper alone.
    function choose(key) {
        const next = all.find(t => t.key === key)
        if (!next || key === current.key) {
            return
        }
        const looks = Object.assign({}, Config.appearance.looks)
        looks[current.key] = {
            accent: Config.appearance.accent,
            wallpaper: { shared: Config.wallpaper.shared, perMonitor: Object.assign({}, Config.wallpaper.perMonitor) }
        }
        const kept = looks[key]
        Config.appearance.looks = looks
        Config.appearance.theme = key
        Config.appearance.accent = Config.normaliseHex(kept ? kept.accent : "") || next.accent
        if (kept && kept.wallpaper) {
            Config.wallpaper.shared = kept.wallpaper.shared || ""
            Config.wallpaper.perMonitor = kept.wallpaper.perMonitor || {}
        }
        Config.save()
    }
}
