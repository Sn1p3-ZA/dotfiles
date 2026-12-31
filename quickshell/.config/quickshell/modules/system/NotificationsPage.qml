import QtQuick

import qs.modules.theme
import qs.modules.ui
import qs.services

Column {
    spacing: Styling.spacing.panel

    PageHeader {
        title: "Notifications"
        settingsPage: "notifications"

        IconButton {
            iconName: Notifications.doNotDisturb ? "bell-off" : "bell"
            toolTipText: "Do Not Disturb"
            onClicked: Notifications.doNotDisturb = !Notifications.doNotDisturb
        }
    }

    NotificationList {
        width: parent.width
    }
}
