//@ pragma UseQApplication
import QtQml
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

import qs.modules.bar
import qs.modules.chat
import qs.modules.news
import qs.modules.notes
import qs.modules.overlays
import qs.modules.settings
import qs.modules.shell
import qs.modules.state
import qs.modules.system
import qs.modules.theme
import qs.modules.time
import qs.services

ShellRoot {
    // Services normally start when something first uses them. These have to run from
    // the start: the clipboard history, the bedtime alert, timers, reminders,
    // crash reports, the morning summary, the sound preset and the private file.
    readonly property var running: [Capture, Crashes, Focus, Timers, Notes, Local, Morning, SoundPreset]

    AppThemes {}

    Bar {}
    HomeMenu {}
    SystemMenu {}
    TrayContextMenu {}
    WindowMenu {}

    Overview {}
    NotificationPopups {}
    MorningCard {}
    VolumePopup {}
    PowerMenu {}
    CaptureMenu {}
    CheatSheet {}
    CommandMenu {}
    PasswordPrompt {}
    CalendarPanel {}
    ChatPanel {}
    NotesPanel {}
    NewsPanel {}
    NewsCard {}
    SettingsWindow {}

    // Bound in keybinds.lua with hl.dsp.global("quickshell:<name>")
    Instantiator {
        model: [
            { name: "home-menu", text: "Left menu", run: () => Panels.toggle("home") },
            { name: "system-menu", text: "Right menu", run: () => Panels.toggle("system") },
            { name: "notifications", text: "Notifications", run: () => Panels.toggle("system", null, "notifications") },
            { name: "calendar", text: "Calendar", run: () => Panels.toggle("calendar") },
            { name: "chat", text: "AI chat", run: () => Panels.toggle("chat") },
            { name: "notes", text: "Notes", run: () => Panels.toggle("notes") },
            { name: "news", text: "News", run: () => Panels.toggle("news") },
            { name: "power-menu", text: "Power menu", run: () => Panels.toggle("power") },
            { name: "commands", text: "Command menu", run: () => Panels.toggle("commands") },
            { name: "cheat-sheet", text: "Shortcuts", run: () => Panels.toggle("keys") },
            { name: "capture-menu", text: "Capture menu", run: () => Panels.toggle("capture") },
            { name: "settings", text: "Settings", run: () => Panels.settingsOpen ? Panels.settingsOpen = false : Panels.openSettings() },
            { name: "clipboard", text: "Clipboard history", run: () => Capture.run("clipboard") },
            { name: "emoji", text: "Emoji", run: () => Capture.run("emoji") },
            { name: "colour", text: "Pick a colour", run: () => Capture.run("colour") },
            { name: "screenshot", text: "Screenshot", run: () => Capture.run("region") },
            { name: "copy-text", text: "Copy text", run: () => Capture.run("text") },
            { name: "record", text: "Record", run: () => Capture.recording ? Capture.stop() : Capture.run("record-region") },
            { name: "qr-code", text: "Read a QR code", run: () => Capture.run("qr") },
            { name: "save-replay", text: "Save the last moments", run: () => Capture.saveReplay() },
            { name: "next-output", text: "Next sound output", run: () => Audio.nextSink() },
            { name: "app-louder", text: "This app louder", run: () => Audio.nudgeApp(0.05) },
            { name: "app-quieter", text: "This app quieter", run: () => Audio.nudgeApp(-0.05) },
            { name: "tablet-monitor", text: "Tablet to the next monitor", run: () => Tablets.next() },
            { name: "next-layout", text: "Next layout", run: () => Layouts.next() },
            { name: "brighter", text: "Brighter", run: () => Brightness.step(5) },
            { name: "darker", text: "Darker", run: () => Brightness.step(-5) }
        ]

        GlobalShortcut {
            required property var modelData
            name: modelData.name
            description: modelData.text
            onPressed: modelData.run()
        }
    }

    // qs ipc call focus mode gaming; "off" ends it
    IpcHandler {
        target: "focus"

        function mode(name: string): string {
            if (name !== "off" && !Focus.names.includes(name)) {
                return "Unknown mode. Use off or one of: " + Focus.names.join(", ")
            }
            Focus.setMode(name === "off" ? "" : name)
            return ""
        }
    }

    // qs ipc call panels toggle home
    IpcHandler {
        target: "panels"

        function toggle(name: string): string {
            if (!Panels.names.includes(name)) {
                return "Unknown panel. Use one of: " + Panels.names.join(", ")
            }
            Panels.toggle(name)
            return ""
        }

        // qs ipc call panels page notifications
        function page(name: string): string {
            if (!Panels.pages.includes(name)) {
                return "Unknown page. Use one of: " + Panels.pages.join(", ")
            }
            Panels.toggle("system", null, name)
            return ""
        }

        function overview(): void {
            Panels.overviewRequested()
        }

        // qs ipc call panels settings displays
        function settings(page: string): void {
            Panels.openSettings(page)
        }

        function close(): void {
            Panels.close()
            Panels.overviewDismissed()
        }
    }
}
