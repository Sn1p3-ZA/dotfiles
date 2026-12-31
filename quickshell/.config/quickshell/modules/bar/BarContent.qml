import QtQuick
import Quickshell.Hyprland

import qs.modules.state
import qs.modules.theme
import qs.modules.ui
import qs.services

Rectangle {
    id: root

    required property var screen
    required property bool full
    readonly property var monitor: Hyprland.monitorFor(screen)

    color: Styling.colors.panelBackground
    radius: Styling.radii.bar

    // Left: go somewhere
    Row {
        id: left
        anchors.left: parent.left
        anchors.leftMargin: Styling.spacing.section
        anchors.verticalCenter: parent.verticalCenter
        spacing: Styling.spacing.workspace

        BarItem {
            visible: root.full
            tooltip: "Menu"
            onClicked: Panels.toggle("home", root.screen)
            onRightClicked: Panels.toggle("power", root.screen)

            IconHandler {
                iconName: "home"
            }
        }

        WorkspaceStrip {
            screen: root.screen
            monitor: root.monitor
        }

        WindowTitle {
            visible: root.full && Config.bar.showTitle && hasWindow
            screen: root.screen
            monitor: root.monitor
            maxWidth: Math.min(480, clock.x - Styling.spacing.barContent - left.x - x)
        }
    }

    // Centre: time
    ClockItem {
        id: clock
        screen: root.screen
        anchors.centerIn: parent
        full: root.full
    }

    // Right on the side monitors: prices
    Loader {
        active: !root.full && Config.news.ticker
        anchors.right: parent.right
        anchors.rightMargin: Styling.spacing.section
        anchors.verticalCenter: parent.verticalCenter

        sourceComponent: Ticker {
            maxWidth: root.width - clock.x - clock.width - Styling.spacing.barContent - Styling.spacing.section
        }
    }

    // Right: the state of the machine
    Row {
        id: right

        property real trayWidth: 0
        property real statusWidth: 0

        anchors.right: parent.right
        anchors.rightMargin: Styling.spacing.section
        anchors.verticalCenter: parent.verticalCenter
        spacing: Styling.spacing.workspace
        visible: root.full

        Repeater {
            model: Array.from(Config.bar.order)

            Loader {
                required property string modelData
                active: root.full
                visible: !!item && item.shown
                // Not ids like "status": Loader has a property of that name, and it wins
                sourceComponent: ({ media: mediaItem, tray: trayItem, status: statusItem })[modelData] || null
            }
        }
    }

    Component {
        id: mediaItem

        MediaItem {
            screen: root.screen
            wanted: Config.bar.showMedia
            maxWidth: Math.min(360, root.width - clock.x - clock.width - right.trayWidth - right.statusWidth - Styling.spacing.barContent * 4)
        }
    }

    Component {
        id: trayItem

        Tray {
            screen: root.screen
            wanted: Config.bar.showTray
            onWidthChanged: right.trayWidth = width
        }
    }

    Component {
        id: statusItem

        StatusIcons {
            screen: root.screen
            onWidthChanged: right.statusWidth = width
        }
    }
}
