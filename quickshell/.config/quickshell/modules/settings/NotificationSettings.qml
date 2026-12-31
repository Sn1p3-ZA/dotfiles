import QtQuick

import qs.modules.theme
import qs.modules.ui
import qs.services

SettingsPage {
    id: root

    readonly property var apps: Notifications.groups.map(g => g.app).concat(Array.from(Config.notifications.silenced))

    title: "Notifications"
    canReset: true
    onReset: Config.reset("notifications")

    Group {
        title: "Popups"

        ComboRow {
            label: "Position"
            options: [{ label: "Top left", value: "left" }, { label: "Top centre", value: "center" }, { label: "Top right", value: "right" }]
            value: Config.notifications.position
            onEdited: v => Config.set("notifications", "position", v)
        }

        SliderRow {
            label: "Stay for"
            description: "Urgent ones stay until you dismiss them"
            from: 2
            to: 20
            step: 1
            value: Config.notifications.seconds
            show: v => v + " s"
            onEdited: v => Config.set("notifications", "seconds", v)
        }
    }

    Group {
        title: "Do Not Disturb"

        ToggleRow {
            label: "On now"
            value: Notifications.doNotDisturb
            onEdited: on => Notifications.doNotDisturb = on
        }

        ToggleRow {
            label: "Turn on every day"
            value: Config.notifications.quiet
            onEdited: on => Config.set("notifications", "quiet", on)
        }

        TextRow {
            label: "From"
            controlWidth: 90
            enabled: Config.notifications.quiet
            value: Config.notifications.quietFrom
            check: t => Config.minutesOf(t) >= 0
            onEdited: v => Config.set("notifications", "quietFrom", v)
        }

        TextRow {
            label: "Until"
            controlWidth: 90
            enabled: Config.notifications.quiet
            value: Config.notifications.quietTo
            check: t => Config.minutesOf(t) >= 0
            onEdited: v => Config.set("notifications", "quietTo", v)
        }
    }

    Group {
        title: "Silent apps"

        StyledText {
            width: parent.width
            wrapMode: Text.WordWrap
            text: "These go straight to the list without a popup. Apps appear here once they have sent something."
            color: Styling.colors.textMuted
        }

        ToggleList {
            items: root.apps.filter((a, i) => root.apps.indexOf(a) === i).map(a => ({ label: a, value: a }))
            chosen: Array.from(Config.notifications.silenced)
            empty: "No notifications yet"
            onEdited: v => Config.set("notifications", "silenced", v)
        }
    }
}
