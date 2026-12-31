import QtQuick
import Quickshell

import qs.services

// Passes the shell's look on to apps that cannot read settings.json.
// Colours are given without the leading #.
Scope {
    id: root

    readonly property var values: ({
        background: bare(Styling.colors.shellBg),
        panel: bare(Styling.colors.panelBackground),
        card: bare(Styling.colors.surfaceCard),
        raised: bare(Styling.colors.surfaceRaised),
        border: bare(Styling.colors.buttonSurface),
        text: bare(Styling.colors.textPrimary),
        textSecondary: bare(Styling.colors.textSecondary),
        textMuted: bare(Styling.colors.textMuted),
        accent: bare(Styling.colors.accent),
        accentInk: bare(Styling.colors.accentInk),
        danger: bare(Styling.colors.danger),
        warning: bare(Styling.colors.warning),
        success: bare(Styling.colors.success),
        info: bare(Styling.colors.info),
        terminalColours: Styling.palette.terminal.map((c, i) => `color${i} ${c}`).join("\n"),
        font: Styling.fonts.family,
        fontBody: Styling.fonts.bar,
        fontLarge: Styling.fonts.section,
        gap: Styling.sizes.gap,
        gapInner: Math.round(Styling.sizes.gap / 2),
        radius: Styling.radii.panel,
        radiusWindow: Styling.radii.window,
        radiusSmall: Styling.radii.small,
        animations: Styling.animation.enabled,
        workspaceRules: Monitors.hyprlandRules,
        displayRules: Displays.luaFor(Config.monitors.layout),
        keyboardLayout: Config.input.layout.replace(/[^a-z,]/g, "") || "us",
        repeatRate: limit(Config.input.repeatRate, 1, 200),
        repeatDelay: limit(Config.input.repeatDelay, 100, 3000),
        sensitivity: limit(Config.input.sensitivity, -1, 1),
        tabletRules: Tablets.hyprlandRules,
        terminal: lua(Config.apps.terminal || Config.defaults.apps.terminal),
        fileManager: lua(Config.apps.files || Config.defaults.apps.files),
        startup: Array.from(Config.apps.startup).map(lua).join(", "),
        idleRules: idleRules,
        nightProfiles: nightProfiles,
        wallpapers: wallpapers,
        changedShortcuts: Object.keys(Config.shortcuts.changed || {}).filter(id => Shortcuts.valid(id)).map(id => [id, Config.shortcuts.changed[id]])
            .filter(([, keys]) => keys === "" || Shortcuts.valid(keys)).map(([id, keys]) => `        [${lua(id)}] = ${lua(keys)},`).join("\n"),
        appShortcuts: Shortcuts.apps.filter(a => Shortcuts.valid(a.keys) && /^[\w.@+-]+$/.test(a.id)).map(a =>
            `        { keys = ${lua(a.keys)}, name = ${lua(a.name)}, run = ${lua("gtk-launch " + a.id)}, classes = { ${Shortcuts.classesOf(a.id).map(lua).join(", ")} } },`).join("\n")
    })

    function limit(value, low, high) {
        return Math.max(low, Math.min(high, Number(value) || 0))
    }

    // A quoted Lua string
    function lua(text) {
        return '"' + String(text).replace(/[\x00-\x1f]/g, "").replace(/\\/g, "\\\\").replace(/"/g, '\\"') + '"'
    }

    // hyprlang has no way to escape these
    function plain(text) {
        return String(text).replace(/[\n{}]/g, "").replace(/#/g, "##")
    }

    readonly property string idleRules: {
        const rules = [
            { minutes: Config.power.dim, on: "hyprctl hyprsunset gamma 40", off: "hyprctl hyprsunset gamma 100", about: "The monitors are external, so hyprsunset dims the picture" },
            { minutes: Config.power.lock, on: "loginctl lock-session", about: "Lock" },
            { minutes: Config.power.screenOff, on: "hyprctl dispatch 'hl.dsp.dpms({ action = \"off\" })'", off: "hyprctl dispatch 'hl.dsp.dpms({ action = \"on\" })'", about: "Screens off" },
            { minutes: Config.power.suspend, on: "systemctl suspend", about: "Suspend" }
        ]
        return rules.filter(r => r.minutes > 0).map(r =>
            `# ${r.about}\nlistener {\n\ttimeout = ${Math.round(r.minutes * 60)}\n\ton-timeout = ${r.on}\n${r.off ? `\ton-resume = ${r.off}\n` : ""}}`).join("\n\n")
    }

    readonly property string nightProfiles: {
        const f = Config.focus
        const day = time => `profile {\n\ttime = ${time}\n\tidentity = true\n}`
        if (!f.nightLight || Config.minutesOf(f.nightFrom) < 0 || Config.minutesOf(f.nightTo) < 0) {
            return day("0:00")
        }
        return `# Day: no colour change\n${day(f.nightTo)}\n\n# Night: warmer. Lower is warmer; 6000 is neutral.\nprofile {\n\ttime = ${f.nightFrom}\n\ttemperature = ${Comfort.nightTemperature}\n}`
    }

    // A folder makes hyprpaper show its pictures in turn
    readonly property string wallpapers: Quickshell.screens.map(s => {
        const w = Config.wallpaper
        const path = (w.perMonitor || {})[s.name] || Wallpapers.path || w.shared || w.folder
        return `wallpaper {\n\tmonitor = ${s.name}\n\tpath = ${plain(path)}\n\tfit_mode = cover\n\ttimeout = ${limit(w.seconds, 5, 86400)}\n}`
    }).join("\n\n")

    function bare(color) {
        return Styling.hex(color).slice(1)
    }

    AppTheme {
        template: "hyprland.lua"
        output: "hypr/hyprland/theme.lua"
        values: root.values
        reloadCommand: ["hyprctl", "reload"]
    }

    AppTheme {
        template: "workspaces.lua"
        output: "hypr/hyprland/workspaces.lua"
        values: root.values
        reloadCommand: ["hyprctl", "reload"]
    }

    AppTheme {
        template: "hyprlock.conf"
        output: "hypr/hyprlock-theme.conf"
        values: root.values
    }

    AppTheme {
        template: "kitty.conf"
        output: "kitty/theme.conf"
        values: root.values
        reloadCommand: ["pkill", "-USR1", "-x", "kitty"]
    }

    AppTheme {
        template: "wofi.css"
        output: "wofi/style.css"
        values: root.values
    }

    AppTheme {
        template: "displays.lua"
        output: "hypr/hyprland/displays.lua"
        values: root.values
        // Already applied while trying it out
    }

    AppTheme {
        template: "input.lua"
        output: "hypr/hyprland/input.lua"
        values: root.values
        reloadCommand: ["hyprctl", "reload"]
    }

    AppTheme {
        template: "apps.lua"
        output: "hypr/hyprland/apps.lua"
        values: root.values
        reloadCommand: ["hyprctl", "reload"]
    }

    AppTheme {
        template: "shortcuts.lua"
        output: "hypr/hyprland/shortcuts.lua"
        values: root.values
        reloadCommand: ["hyprctl", "reload"]
    }

    AppTheme {
        template: "hypridle.conf"
        output: "hypr/hypridle.conf"
        values: root.values
        reloadCommand: ["sh", "-c", "pkill -x hypridle; sleep 0.5; exec setsid -f hypridle >/dev/null 2>&1"]
    }

    AppTheme {
        template: "hyprsunset.conf"
        output: "hypr/hyprsunset.conf"
        values: root.values
        reloadCommand: ["systemctl", "--user", "restart", "hyprsunset"]
    }

    AppTheme {
        template: "hyprpaper.conf"
        output: "hypr/hyprpaper.conf"
        values: root.values
        ready: Wallpapers.ready
        reloadCommand: ["sh", "-c", "pkill -x hyprpaper; sleep 0.5; exec setsid -f hyprpaper >/dev/null 2>&1"]
    }

    AppTheme {
        template: "gtk.css"
        output: "gtk-3.0/gtk.css"
        values: root.values
    }

    AppTheme {
        template: "gtk.css"
        output: "gtk-4.0/gtk.css"
        values: root.values
    }

    AppTheme {
        template: "gtk-settings.ini"
        output: "gtk-3.0/settings.ini"
        values: root.values
    }

    // Dolphin, Kdenlive and KDE Connect read these when they start
    AppTheme {
        template: "kde.colors"
        output: "../.local/share/color-schemes/Desktop.colors"
        values: root.values
        reloadCommand: [Quickshell.shellPath("scripts/kde-colors.py")]
    }

    AppTheme {
        template: "kde-fonts.conf"
        output: "fontconfig/conf.d/50-kde-apps.conf"
        values: root.values
    }

    // GTK 4 apps, and web pages in most browsers, ask for this instead
    Component.onCompleted: Quickshell.execDetached(["gsettings", "set", "org.gnome.desktop.interface", "color-scheme", "prefer-dark"])
}
