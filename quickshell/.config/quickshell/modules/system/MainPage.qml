import QtQuick
import Quickshell.Bluetooth
import Quickshell.Networking

import qs.modules.state
import qs.modules.theme
import qs.modules.ui
import qs.services

Column {
    id: root

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var connected: Bluetooth.devices.values.filter(d => d.connected)
    readonly property real tileWidth: (width - tiles.spacing) / 2

    spacing: Styling.spacing.panelInner

    Component.onCompleted: Vpn.refresh()

    Grid {
        id: tiles
        columns: 2
        spacing: Styling.spacing.workspace

        Tile {
            width: root.tileWidth
            iconName: Networking.wifiEnabled ? "wifi" : "wifi-off"
            title: "Wi-Fi"
            status: !Networking.wifiEnabled ? "Off" : NetworkStatus.wifiNetwork ? NetworkStatus.wifiNetwork.name : NetworkStatus.wired ? "Using cable" : "Not connected"
            on: Networking.wifiEnabled
            expandable: true
            onToggled: Networking.wifiEnabled = !Networking.wifiEnabled
            onExpanded: Panels.page = "wifi"
        }

        Tile {
            width: root.tileWidth
            iconName: on ? "bluetooth" : "bluetooth-off"
            title: "Bluetooth"
            status: !root.adapter ? "Not available" : !on ? "Off" : root.connected.length > 0 ? root.connected.map(d => d.name).join(", ") : "Nothing connected"
            on: !!root.adapter && root.adapter.enabled
            enabled: !!root.adapter
            expandable: true
            onToggled: root.adapter.enabled = !root.adapter.enabled
            onExpanded: Panels.page = "bluetooth"
        }

        Tile {
            width: root.tileWidth
            iconName: "shield"
            title: "VPN"
            status: Vpn.active.length > 0 ? Vpn.active.join(", ") : "Off"
            on: Vpn.active.length > 0
            expandable: true
            // Several VPNs, so there is no single thing to switch
            onToggled: Panels.page = "vpn"
            onExpanded: Panels.page = "vpn"
        }

        Tile {
            width: root.tileWidth
            iconName: Notifications.doNotDisturb ? "bell-off" : "bell"
            title: "Do Not Disturb"
            status: Notifications.doNotDisturb ? "Urgent only" : "Off"
            on: Notifications.doNotDisturb
            onToggled: Notifications.doNotDisturb = !Notifications.doNotDisturb
        }

        Tile {
            width: root.tileWidth
            iconName: "moon"
            title: "Night light"
            status: Comfort.nightLight ? "On" : "Off"
            on: Comfort.nightLight
            onToggled: Comfort.setNightLight(!Comfort.nightLight)
        }

        Tile {
            width: root.tileWidth
            iconName: "coffee"
            title: "Stay awake"
            status: Comfort.stayAwake ? "Will not lock" : "Off"
            on: Comfort.stayAwake
            onToggled: Comfort.stayAwake = !Comfort.stayAwake
        }

        Tile {
            width: root.tileWidth
            iconName: "briefcase"
            title: "Focus"
            status: Focus.titleOf(Focus.active)
            on: Focus.active !== ""
            expandable: true
            onToggled: Focus.active !== "" ? Focus.setMode("") : Panels.page = "focus"
            onExpanded: Panels.page = "focus"
        }

        Tile {
            width: root.tileWidth
            iconName: Capture.recording ? "circle-stop" : "camera"
            title: "Capture"
            status: Capture.recording ? "Recording" : "Screenshot or record"
            on: Capture.recording
            onToggled: Capture.recording ? Capture.stop() : Panels.open("capture", Panels.screen)
        }
    }

    Tile {
        visible: Phones.paired.length > 0
        width: parent.width
        iconName: Phones.iconOf(Phones.connected[0] || Phones.paired[0] || {})
        title: Phones.connected.length > 0 ? Phones.connected.map(d => d.name).join(", ") : "Phones and tablets"
        status: Phones.connected.length > 0 ? Phones.connected.map(Phones.statusOf).join(" · ") : "Not connected"
        on: Phones.connected.length > 0
        expandable: true
        // Several devices and actions, so there is no single thing to switch
        onToggled: Panels.page = "phones"
        onExpanded: Panels.page = "phones"
    }

    Tile {
        visible: Tablets.connected.length > 0
        width: parent.width
        iconName: "pencil"
        title: Tablets.connected.map(t => Tablets.titleOf(t.name)).join(", ")
        status: visible ? "Draws on " + Tablets.outputName(Tablets.of(Tablets.connected[0].name).output) + (Tablets.battery ? ` · ${Math.round(Tablets.battery.percentage * 100)}%` : "") : ""
        expandable: true
        onToggled: Tablets.next()
        onExpanded: Panels.openSettings("tablet")
    }

    Tile {
        visible: Cloud.all.length > 0
        width: parent.width
        iconName: "cloud"
        title: "Cloud storage"
        status: Cloud.waiting > 0 ? Cloud.waiting + " to upload" : Cloud.broken.length > 0 ? "Problem with " + Cloud.broken.map(a => a.name).join(", ")
            : Cloud.connected.length > 0 ? Cloud.connected.map(a => a.name).join(", ") : "Not connected"
        on: Cloud.connected.length > 0
        expandable: true
        // Several accounts, so there is no single thing to switch
        onToggled: Panels.page = "cloud"
        onExpanded: Panels.page = "cloud"
    }

    Column {
        width: parent.width

        VolumeRow {
            node: Audio.sink

            IconButton {
                iconName: "chevron-right"
                iconWidth: 16
                iconHeight: 16
                onClicked: Panels.page = "sound"
            }
        }

        VolumeRow {
            node: Audio.source
            iconName: "mic"
            mutedIconName: "mic-off"

            IconButton {
                iconName: "chevron-right"
                iconWidth: 16
                iconHeight: 16
                onClicked: Panels.page = "sound"
            }
        }
    }

    BrightnessRow {
        visible: Brightness.available
        level: Brightness.average
        onEdited: v => Brightness.setAll(v)

        IconButton {
            iconName: "chevron-right"
            iconWidth: 16
            iconHeight: 16
            onClicked: Panels.page = "brightness"
        }
    }

    MediaCard {
        width: parent.width
        visible: MprisPlayer.hasPlayer
    }

    StatsRow {
        width: parent.width
    }

    Rectangle {
        width: parent.width
        height: 1
        color: Styling.colors.borderSubtle
    }

    NotificationList {
        width: parent.width
    }
}
