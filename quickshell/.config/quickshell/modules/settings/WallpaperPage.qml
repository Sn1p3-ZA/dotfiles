import QtQuick
import Quickshell
import Quickshell.Io

import qs.modules.theme
import qs.modules.ui
import qs.services

SettingsPage {
    id: root

    property string target: "" // a monitor name, or "" for all
    property var files: []
    readonly property string chosen: target === "" ? Config.wallpaper.shared : (Config.wallpaper.perMonitor || {})[target] || ""

    title: "Wallpaper"
    canReset: true
    onReset: Config.reset("wallpaper")

    function choose(path) {
        if (target === "" && Config.wallpaper.source !== "own") {
            Config.set("wallpaper", "source", "own")
        }
        if (target === "") {
            Config.wallpaper.perMonitor = {}
            Config.set("wallpaper", "shared", path)
        } else {
            const next = Object.assign({}, Config.wallpaper.perMonitor)
            if (path === "") {
                delete next[target]
            } else {
                next[target] = path
            }
            Config.set("wallpaper", "perMonitor", next)
        }
    }

    Process {
        id: lister
        running: true
        command: ["find", "-L", Config.expandHome(Config.wallpaper.folder), "-maxdepth", "2", "-type", "f", "(", "-iname", "*.jpg", "-o", "-iname", "*.jpeg", "-o", "-iname", "*.png", "-o", "-iname", "*.webp", ")"]
        onCommandChanged: running = true
        stdout: StdioCollector {
            onStreamFinished: root.files = text.split("\n").filter(f => f !== "").sort()
        }
    }

    Group {
        ComboRow {
            label: "Show"
            controlWidth: 300
            options: [
                { label: "My pictures", value: "own" },
                { label: "My pictures, by the time of day", value: "time" },
                { label: "Bing's picture of the day", value: "bing" },
                { label: "NASA's image of the day", value: "nasa" }
            ]
            value: Config.wallpaper.source
            onEdited: v => Config.set("wallpaper", "source", v)
        }

        SettingsRow {
            visible: Wallpapers.daily
            label: Wallpapers.problem || (Wallpapers.from === Wallpapers.source ? Wallpapers.title : "Getting the picture…")
            description: "A monitor with its own picture keeps it"

            Button {
                enabled: Wallpapers.path !== ""
                text: kept ? "Copied" : "Keep this one"
                property bool kept: false
                onClicked: {
                    Wallpapers.keep()
                    kept = true
                }
            }
        }

        TextRow {
            visible: Config.wallpaper.source === "time"
            label: "Bright from"
            description: "The brighter half of the folder by day, the darker half after that"
            controlWidth: 90
            value: Config.wallpaper.brightFrom
            check: t => Config.minutesOf(t) >= 0
            onEdited: v => Config.set("wallpaper", "brightFrom", v)
        }

        TextRow {
            visible: Config.wallpaper.source === "time"
            label: "Dark from"
            controlWidth: 90
            value: Config.wallpaper.brightTo
            check: t => Config.minutesOf(t) >= 0
            onEdited: v => Config.set("wallpaper", "brightTo", v)
        }

        TextRow {
            label: "Folder"
            controlWidth: 300
            value: Config.wallpaper.folder
            check: text => text !== ""
            onEdited: v => Config.set("wallpaper", "folder", v)
        }

        ComboRow {
            label: "Change on"
            options: [{ label: "All monitors", value: "" }].concat(Quickshell.screens.map(s => ({ label: s.name, value: s.name })))
            value: root.target
            onEdited: v => root.target = v
        }

        ToggleRow {
            visible: Config.wallpaper.source === "own" || root.target !== ""
            label: "Slideshow"
            description: root.target === "" ? "Shows every picture in the folder in turn" : "This monitor follows the setting for all monitors"
            value: root.chosen === ""
            onEdited: on => root.choose(on || root.files.length === 0 ? "" : root.files[0])
        }

        ComboRow {
            label: "New picture every"
            options: [{ label: "30 seconds", value: 30 }, { label: "Minute", value: 60 }, { label: "5 minutes", value: 300 }, { label: "30 minutes", value: 1800 }, { label: "Hour", value: 3600 }]
            value: Config.wallpaper.seconds
            onEdited: v => Config.set("wallpaper", "seconds", v)
        }
    }

    Flow {
        width: parent.width
        spacing: Styling.spacing.panel

        Repeater {
            model: root.files

            Rectangle {
                id: card

                required property string modelData
                readonly property bool selected: root.chosen === modelData

                width: (parent.width - Styling.spacing.panel * 2) / 3
                height: width * 9 / 16
                radius: Styling.radii.small
                color: Styling.colors.surfaceCard

                Image {
                    anchors.fill: parent
                    source: "file://" + encodeURI(card.modelData).replace(/#/g, "%23").replace(/\?/g, "%3F")
                    sourceSize.width: 400
                    asynchronous: true
                    fillMode: Image.PreserveAspectCrop
                }

                Rectangle {
                    anchors.fill: parent
                    color: "transparent"
                    radius: parent.radius
                    border.width: card.selected || mouse.containsMouse ? 3 : 0
                    border.color: card.selected ? Styling.colors.accent : Styling.colors.textMuted
                }

                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: root.choose(card.modelData)
                }
            }
        }

        StyledText {
            visible: root.files.length === 0
            text: "No pictures in this folder"
            color: Styling.colors.textMuted
        }
    }
}
