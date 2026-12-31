import QtQuick

import qs.modules.state
import qs.modules.theme
import qs.modules.ui
import qs.services

// Grouped by app. A group shows its latest notification until it is opened.
Column {
    id: root

    property var openApps: []

    spacing: Styling.spacing.workspace

    Component.onCompleted: Notifications.unread = 0

    Connections {
        target: Notifications

        function onUnreadChanged() {
            Notifications.unread = 0
        }
    }

    Item {
        width: parent.width
        implicitHeight: Styling.controls.heightSmall

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: Notifications.all.length > 0 ? "Notifications" : "No notifications"
            color: Notifications.all.length > 0 ? Styling.colors.textPrimary : Styling.colors.textMuted
            font.pixelSize: Styling.fonts.subtitle
            font.bold: Notifications.all.length > 0
        }

        Button {
            anchors.right: parent.right
            visible: Notifications.all.length > 0
            size: "sm"
            variant: "ghost"
            text: "Clear all"
            onClicked: Notifications.clear(Notifications.all)
        }
    }

    Repeater {
        model: Notifications.groups

        Column {
            id: group

            required property var modelData
            readonly property bool expanded: root.openApps.includes(modelData.app)

            width: root.width
            spacing: Styling.spacing.tight

            Repeater {
                model: group.expanded ? group.modelData.items : group.modelData.items.slice(0, 1)

                NotificationCard {
                    required property var modelData
                    width: group.width
                    item: modelData
                    onActivated: Panels.close()
                }
            }

            Row {
                visible: group.modelData.items.length > 1
                anchors.right: parent.right

                Button {
                    size: "sm"
                    variant: "ghost"
                    text: group.expanded ? "Show less" : `${group.modelData.items.length - 1} more from ${group.modelData.app}`
                    onClicked: root.openApps = group.expanded
                        ? root.openApps.filter(a => a !== group.modelData.app)
                        : root.openApps.concat([group.modelData.app])
                }

                Button {
                    size: "sm"
                    variant: "ghost"
                    text: "Clear"
                    onClicked: Notifications.clear(group.modelData.items)
                }
            }
        }
    }

    StyledText {
        visible: Notifications.snoozed.length > 0
        topPadding: Styling.spacing.section
        text: "Snoozed"
        color: Styling.colors.textMuted
    }

    Repeater {
        model: Notifications.snoozed

        Rectangle {
            id: later

            required property var modelData

            width: root.width
            implicitHeight: Styling.controls.height + Styling.spacing.section
            radius: Styling.radii.card
            color: Styling.colors.surfaceCard

            StyledText {
                anchors.left: parent.left
                anchors.leftMargin: Styling.spacing.panel
                anchors.right: until.left
                anchors.rightMargin: Styling.spacing.section
                anchors.verticalCenter: parent.verticalCenter
                text: Notifications.plain(later.modelData.title).replace(/\n/g, " ")
                elide: Text.ElideRight
            }

            StyledText {
                id: until
                anchors.right: now.left
                anchors.rightMargin: Styling.spacing.section
                anchors.verticalCenter: parent.verticalCenter
                text: Notes.describe(later.modelData.until)
                color: Styling.colors.textMuted
                font.pixelSize: Styling.fonts.small
            }

            Button {
                id: now
                anchors.right: drop.left
                anchors.rightMargin: Styling.spacing.tight
                anchors.verticalCenter: parent.verticalCenter
                size: "sm"
                text: "Now"
                onClicked: Notifications.wake(later.modelData.key)
            }

            IconButton {
                id: drop
                anchors.right: parent.right
                anchors.rightMargin: Styling.spacing.tight
                anchors.verticalCenter: parent.verticalCenter
                width: 22
                height: 22
                iconName: "x"
                iconWidth: 14
                iconHeight: 14
                onClicked: Notifications.dropSnoozed(later.modelData.key)
            }
        }
    }
}
