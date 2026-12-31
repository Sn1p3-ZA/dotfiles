import QtQuick
import Quickshell.Bluetooth

import qs.modules.theme
import qs.modules.ui

Column {
    id: root

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool on: !!adapter && adapter.enabled
    readonly property var devices: Bluetooth.devices.values
    readonly property var paired: devices.filter(d => d.paired).sort((a, b) => (b.connected - a.connected) || a.name.localeCompare(b.name))
    // Devices without a name only show an address, which helps nobody
    readonly property var found: devices.filter(d => !d.paired && d.deviceName !== "")

    spacing: Styling.spacing.workspace

    // Look for devices only while this page is open
    Component.onCompleted: if (on) adapter.discovering = true
    Component.onDestruction: if (on) adapter.discovering = false
    onOnChanged: if (on) adapter.discovering = true

    PageHeader {
        title: "Bluetooth"
        settingsPage: "bluetooth"

        Switch {
            checked: root.on
            enabled: !!root.adapter
            onCheckedEdited: value => root.adapter.enabled = value
        }
    }

    StyledText {
        visible: !root.on
        text: root.adapter ? "Bluetooth is off" : "No Bluetooth adapter found"
        color: Styling.colors.textMuted
    }

    StyledText {
        visible: root.on && root.paired.length > 0
        text: "Your devices"
        color: Styling.colors.textMuted
    }

    Repeater {
        model: root.on ? root.paired : []

        ChoiceRow {
            id: device

            required property var modelData

            text: modelData.name
            chosen: modelData.connected
            detail: {
                if (modelData.state === BluetoothDeviceState.Connecting) {
                    return "Connecting…"
                }
                if (!modelData.connected) {
                    return ""
                }
                return modelData.batteryAvailable ? Math.round(modelData.battery * 100) + "%" : "Connected"
            }
            onClicked: modelData.connected ? modelData.disconnect() : modelData.connect()

            IconButton {
                iconName: "trash"
                iconWidth: 14
                iconHeight: 14
                iconColor: Styling.colors.textMuted
                toolTipText: "Forget"
                onClicked: device.modelData.forget()
            }
        }
    }

    StyledText {
        visible: root.on
        text: root.found.length > 0 ? "Nearby" : "Looking for devices…"
        color: Styling.colors.textMuted
    }

    Repeater {
        model: root.on ? root.found : []

        ChoiceRow {
            required property var modelData
            text: modelData.name
            detail: modelData.pairing ? "Pairing…" : "Pair"
            onClicked: {
                modelData.trusted = true
                modelData.pair()
            }
        }
    }
}
