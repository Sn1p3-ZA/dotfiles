import QtQuick
import Quickshell
import Quickshell.Io

import qs.modules.theme
import qs.modules.ui
import qs.services

SettingsPage {
    id: root

    property string browser: ""

    title: "Default apps"
    canReset: true
    onReset: {
        Config.reset("apps")
        Config.reset("menu")
    }

    function lines(text) {
        return text.split("\n").map(l => l.trim()).filter(l => l !== "")
    }

    Process {
        running: true
        command: ["xdg-settings", "get", "default-web-browser"]
        stdout: StdioCollector {
            onStreamFinished: root.browser = text.trim().replace(/\.desktop$/, "")
        }
    }

    Group {
        ComboRow {
            label: "Web browser"
            options: Apps.all.filter(a => Array.from(a.categories).includes("WebBrowser")).map(a => ({ label: a.name, value: a.id }))
            value: root.browser
            onEdited: id => {
                root.browser = id
                Quickshell.execDetached(["xdg-settings", "set", "default-web-browser", id + ".desktop"])
            }
        }

        TextRow {
            label: "Terminal"
            description: "Opens with Super+Q"
            value: Config.apps.terminal
            check: t => t !== ""
            onEdited: v => Config.set("apps", "terminal", v)
        }

        TextRow {
            label: "File manager"
            description: "Opens with Super+E, and for places in the left menu"
            value: Config.apps.files
            check: t => t !== ""
            onEdited: v => Config.set("apps", "files", v)
        }
    }

    Group {
        title: "Pinned in the left menu"

        Repeater {
            model: Apps.pinned

            SettingsRow {
                id: pin

                required property var modelData
                label: modelData.name

                IconButton {
                    iconName: "x"
                    iconWidth: 16
                    iconHeight: 16
                    toolTipText: "Unpin"
                    onClicked: Apps.togglePin(pin.modelData.id)
                }
            }
        }

        ComboRow {
            label: "Add an app"
            options: Apps.all.filter(a => !a.noDisplay && !Apps.isPinned(a.id)).map(a => ({ label: a.name, value: a.id }))
            onEdited: id => Apps.togglePin(id)
        }
    }

    Group {
        title: "Places in the left menu, one folder per line"

        TextArea {
            width: parent.width
            text: Array.from(Config.menu.places).join("\n")
            onEditingFinished: Config.set("menu", "places", root.lines(text))
        }
    }

    Group {
        title: "Start at login, one command per line"

        TextArea {
            width: parent.width
            placeholderText: "discord --start-minimized"
            text: Array.from(Config.apps.startup).join("\n")
            onEditingFinished: Config.set("apps", "startup", root.lines(text))
        }
    }
}
