import QtQuick

import qs.modules.theme
import qs.modules.ui
import qs.services

SettingsPage {
    id: root

    property var chosen: null // the app that is getting a shortcut
    readonly property var groups: {
        const names = Shortcuts.list.map(b => b.group).filter((g, i, all) => g !== "Apps" && all.indexOf(g) === i)
        return names.map(name => ({ name: name, items: merged(Shortcuts.list.filter(b => b.group === name)) }))
    }

    title: "Shortcuts"
    description: "Click the keys to change them"
    canReset: true
    // Added apps stay
    onReset: Config.reset("shortcuts", ["changed"])

    Component.onCompleted: Shortcuts.refreshList()

    // One row for an action on a run of keys
    function merged(items) {
        return items.filter((b, i) => items.findIndex(o => o.text === b.text) === i).map(b => {
            const same = items.filter(o => o.text === b.text)
            return same.length === 1 ? b : Object.assign({}, b, { run: same.map(o => o.id) })
        })
    }

    function keysOf(item) {
        return item.run ? `${item.run[0]} … ${item.run[item.run.length - 1].split(" + ").pop()}` : Shortcuts.current(item.id)
    }

    component Own: ShortcutRow {
        required property var modelData
        label: modelData.text
        shortcutId: modelData.id
        fixed: modelData.fixed
        keys: root.keysOf(modelData)
        changed: !fixed && Shortcuts.isChanged(modelData.id)
        onPicked: keys => Shortcuts.change(modelData.id, keys)
        onRemoved: Shortcuts.change(modelData.id, "")
        onRestored: Shortcuts.change(modelData.id, modelData.id)
    }

    Group {
        title: "Apps"

        StyledText {
            width: parent.width
            wrapMode: Text.WordWrap
            text: "Goes to the app, or starts it when it is not open. Pressed again, it goes to the app's next window."
            color: Styling.colors.textMuted
        }

        Repeater {
            model: Shortcuts.list.filter(b => b.group === "Apps")
            Own {}
        }

        Repeater {
            model: Shortcuts.apps

            ShortcutRow {
                required property var modelData
                label: modelData.name
                shortcutId: modelData.id
                keys: modelData.keys
                onPicked: keys => Shortcuts.setApp(modelData.id, modelData.name, keys)
                onRemoved: Shortcuts.removeApp(modelData.id)
            }
        }

        SettingsRow {
            visible: root.chosen === null
            label: "Add an app"

            TextField {
                id: search
                width: 240
                placeholderText: "Type its name"
                onAccepted: {
                    if (matches.count > 0) {
                        root.chosen = matches.model[0]
                    }
                }
            }
        }

        Repeater {
            id: matches
            model: {
                const wanted = search.text.trim().toLowerCase()
                if (wanted === "" || root.chosen !== null) {
                    return []
                }
                const free = Apps.all.filter(e => !Shortcuts.apps.some(a => a.id === e.id) && e.name.toLowerCase().includes(wanted))
                return free.sort((a, b) => b.name.toLowerCase().startsWith(wanted) - a.name.toLowerCase().startsWith(wanted)).slice(0, 6)
            }

            MenuItem {
                required property var modelData
                iconName: "plus"
                text: modelData.name
                onClicked: root.chosen = modelData
            }
        }

        ShortcutRow {
            visible: root.chosen !== null
            label: root.chosen ? root.chosen.name : ""
            shortcutId: root.chosen ? root.chosen.id : ""
            keys: ""
            placeholder: "Choose keys"
            removable: false
            onPicked: keys => {
                Shortcuts.setApp(root.chosen.id, root.chosen.name, keys)
                root.chosen = null
                search.clear()
            }
        }

        Button {
            visible: root.chosen !== null
            size: "sm"
            variant: "ghost"
            text: "Choose another app"
            onClicked: root.chosen = null
        }
    }

    Repeater {
        model: root.groups

        Group {
            id: group

            required property var modelData

            title: modelData.name

            Repeater {
                model: group.modelData.items
                Own {}
            }
        }
    }
}
