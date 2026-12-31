import QtQuick
import Quickshell

import qs.modules.theme
import qs.modules.ui
import qs.services

SettingsPage {
    id: root

    title: "Workspaces"
    description: "Which numbers live on which monitor. The first one opens at login."
    canReset: true
    onReset: Config.reset("monitors", ["workspaces"])

    function parse(text) {
        return text.split(/[\s,]+/).filter(p => p !== "").map(Number)
    }

    function valid(name, text) {
        const wanted = parse(text)
        const taken = Object.keys(Config.monitors.workspaces).filter(n => n !== name).reduce((all, n) => all.concat(Monitors.workspacesFor(n)), [])
        return wanted.length > 0 && wanted.every((n, i) => Number.isInteger(n) && n > 0 && n < 100 && wanted.indexOf(n) === i && !taken.includes(n))
    }

    Group {
        Repeater {
            model: Quickshell.screens

            TextRow {
                required property var modelData
                label: modelData.name
                description: modelData.model || ""
                placeholder: "1, 2, 3"
                value: Monitors.workspacesFor(modelData.name).join(", ")
                check: text => root.valid(modelData.name, text)
                onEdited: text => {
                    const next = Object.assign({}, Config.monitors.workspaces)
                    next[modelData.name] = root.parse(text)
                    Config.set("monitors", "workspaces", next)
                }
            }
        }

        StyledText {
            width: parent.width
            wrapMode: Text.WordWrap
            text: "Numbers from 1 to 99, each on one monitor only. A red box means a number is already used."
            color: Styling.colors.textMuted
        }
    }
}
