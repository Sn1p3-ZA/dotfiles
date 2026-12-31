pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Networking

Singleton {
    id: root

    readonly property var devices: Networking.devices.values
    readonly property var wired: devices.find(d => d.type === DeviceType.Wired && d.connected) || null
    readonly property var wifi: devices.find(d => d.type === DeviceType.Wifi && d.connected) || null
    readonly property var wifiNetwork: wifi ? wifi.networks.values.find(n => n.connected) || null : null

    readonly property bool connected: wired !== null || wifi !== null
    // Connected to something, but the internet cannot be reached
    readonly property bool limited: connected && (Networking.connectivity === NetworkConnectivity.None
        || Networking.connectivity === NetworkConnectivity.Limited
        || Networking.connectivity === NetworkConnectivity.Portal)

    readonly property string icon: {
        if (wired) {
            return "ethernet-port"
        }
        if (!wifi) {
            return "globe-off"
        }
        const strength = wifiNetwork ? wifiNetwork.signalStrength : 1
        return strength > 0.66 ? "wifi" : strength > 0.33 ? "wifi-high" : "wifi-low"
    }

    readonly property string summary: {
        if (!connected) {
            return "Not connected"
        }
        const name = wired ? "Wired" : wifiNetwork ? `${wifiNetwork.name}, ${Math.round(wifiNetwork.signalStrength * 100)}%` : "Wi-Fi"
        if (Networking.connectivity === NetworkConnectivity.Portal) {
            return name + ", sign-in needed"
        }
        return limited ? name + ", no internet" : name
    }
}
