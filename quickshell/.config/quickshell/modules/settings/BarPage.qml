import QtQuick
import Quickshell.Services.SystemTray

import qs.modules.theme
import qs.modules.ui
import qs.services

SettingsPage {
    id: root

    readonly property var order: Array.from(Config.bar.order)

    title: "Bar"
    canReset: true
    onReset: Config.reset("bar")

    function move(index, by) {
        const next = order.slice()
        next.splice(index + by, 0, next.splice(index, 1)[0])
        Config.set("bar", "order", next)
    }

    Group {
        title: "Show"

        ToggleRow {
            label: "Window title"
            value: Config.bar.showTitle
            onEdited: on => Config.set("bar", "showTitle", on)
        }

        ToggleRow {
            label: "Date next to the time"
            value: Config.bar.showDate
            onEdited: on => Config.set("bar", "showDate", on)
        }

        ToggleRow {
            label: "What is playing"
            value: Config.bar.showMedia
            onEdited: on => Config.set("bar", "showMedia", on)
        }

        ToggleRow {
            label: "App icons"
            value: Config.bar.showTray
            onEdited: on => Config.set("bar", "showTray", on)
        }

        ComboRow {
            label: "Clock"
            options: [{ label: "24 hours", value: true }, { label: "12 hours", value: false }]
            value: Config.bar.clock24
            onEdited: v => Config.set("bar", "clock24", v)
        }
    }

    Group {
        title: "Order on the right"

        Repeater {
            model: root.order

            SettingsRow {
                id: row

                required property string modelData
                required property int index

                label: ({ media: "What is playing", tray: "App icons", status: "Status icons" })[modelData] || modelData

                Row {
                    IconButton {
                        enabled: row.index > 0
                        iconName: "chevron-left"
                        onClicked: root.move(row.index, -1)
                    }

                    IconButton {
                        enabled: row.index < root.order.length - 1
                        iconName: "chevron-right"
                        onClicked: root.move(row.index, 1)
                    }
                }
            }
        }
    }

    Group {
        title: "App icons that always show"

        StyledText {
            width: parent.width
            wrapMode: Text.WordWrap
            text: "Turn some on and the rest fold behind an arrow. With none on, all of them show."
            color: Styling.colors.textMuted
        }

        ToggleList {
            items: SystemTray.items.values.map(i => ({ label: i.tooltipTitle || i.title || i.id, value: i.id }))
            chosen: Array.from(Config.bar.pinnedTray)
            empty: "No apps have an icon right now"
            onEdited: v => Config.set("bar", "pinnedTray", v)
        }
    }
}
