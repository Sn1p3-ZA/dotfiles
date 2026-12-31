import QtQuick
import Quickshell.Networking

import qs.modules.theme
import qs.modules.ui
import qs.services

Column {
    id: root

    readonly property var device: NetworkStatus.devices.find(d => d.type === DeviceType.Wifi) || null
    readonly property var networks: device
        ? device.networks.values.filter(n => n.name !== "").sort((a, b) => (b.connected - a.connected) || (b.known - a.known) || (b.signalStrength - a.signalStrength))
        : []
    property var asking: null // the network whose password is being typed
    property string problem: ""

    spacing: Styling.spacing.workspace

    // Look for networks only while this page is open
    Component.onCompleted: if (device) device.scannerEnabled = true
    Component.onDestruction: if (device) device.scannerEnabled = false

    function isOpen(network) {
        return network.security === WifiSecurityType.Open || network.security === WifiSecurityType.Owe
    }

    function usesPassword(network) {
        return [WifiSecurityType.Sae, WifiSecurityType.Wpa2Psk, WifiSecurityType.WpaPsk].includes(network.security)
    }

    function choose(network) {
        problem = ""
        asking = null
        if (network.connected) {
            network.disconnect()
        } else if (network.known || isOpen(network)) {
            network.connect()
        } else if (usesPassword(network)) {
            asking = network
        } else {
            problem = `${network.name} needs a kind of sign-in this menu cannot do. Use nmtui.`
        }
    }

    PageHeader {
        title: "Wi-Fi"
        settingsPage: "network"

        Switch {
            checked: Networking.wifiEnabled
            onCheckedEdited: on => Networking.wifiEnabled = on
        }
    }

    StyledText {
        width: parent.width
        visible: text !== ""
        wrapMode: Text.WordWrap
        color: root.problem !== "" ? Styling.colors.warning : Styling.colors.textMuted
        text: {
            if (root.problem !== "") {
                return root.problem
            }
            if (!root.device) {
                return "No Wi-Fi card found"
            }
            if (!Networking.wifiEnabled) {
                return "Wi-Fi is off"
            }
            return root.networks.length === 0 ? "Looking for networks…" : ""
        }
    }

    Repeater {
        model: Networking.wifiEnabled ? root.networks : []

        Column {
            id: entry

            required property var modelData

            width: root.width
            spacing: Styling.spacing.tight

            Connections {
                target: entry.modelData

                function onConnectionFailed(reason) {
                    if (reason === ConnectionFailReason.NoSecrets || reason === ConnectionFailReason.WifiAuthTimeout) {
                        root.problem = `Could not join ${entry.modelData.name}. Check the password.`
                        root.asking = entry.modelData
                    } else {
                        root.problem = `Could not join ${entry.modelData.name}`
                    }
                }
            }

            ChoiceRow {
                text: entry.modelData.name
                chosen: entry.modelData.connected
                iconName: entry.modelData.signalStrength > 0.66 ? "wifi" : entry.modelData.signalStrength > 0.33 ? "wifi-high" : "wifi-low"
                detail: entry.modelData.connected ? "Connected" : entry.modelData.stateChanging ? "Connecting…" : entry.modelData.known ? "Saved" : ""
                onClicked: root.choose(entry.modelData)

                IconHandler {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !entry.modelData.known && !root.isOpen(entry.modelData)
                    iconName: "lock"
                    iconWidth: 14
                    iconHeight: 14
                    iconColor: Styling.colors.textMuted
                }

                IconButton {
                    visible: entry.modelData.known
                    iconName: "trash"
                    iconWidth: 14
                    iconHeight: 14
                    iconColor: Styling.colors.textMuted
                    toolTipText: "Forget"
                    onClicked: entry.modelData.forget()
                }
            }

            TextField {
                visible: root.asking === entry.modelData
                width: parent.width
                echoMode: TextInput.Password
                placeholderText: "Password, then Enter"
                onVisibleChanged: if (visible) forceActiveFocus()
                onAccepted: {
                    root.problem = ""
                    entry.modelData.connectWithPsk(text)
                    text = ""
                    root.asking = null
                }
            }
        }
    }
}
