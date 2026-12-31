import QtQuick

import qs.modules.state
import qs.modules.theme
import qs.modules.ui
import qs.services

Column {
    id: root

    spacing: Styling.spacing.workspace

    Component.onCompleted: Vpn.refresh()

    PageHeader {
        title: "VPN"
        settingsPage: "network"
    }

    Repeater {
        model: [
            { key: "tailscale", name: "Tailscale", canSwitch: true },
            { key: "netbird", name: "NetBird", canSwitch: true },
            { key: "zerotier", name: "ZeroTier", canSwitch: false }
        ]

        SettingsRow {
            id: row

            required property var modelData
            readonly property string state: Vpn[modelData.key]

            width: root.width
            label: modelData.name
            description: ({ on: "Connected", off: "Off", login: "Signed out", missing: "Not available" })[state]

            Switch {
                visible: row.modelData.canSwitch && (row.state === "on" || row.state === "off")
                enabled: !Vpn.busy
                checked: row.state === "on"
                onCheckedEdited: Vpn.toggle(row.modelData.key)
            }

            Button {
                visible: row.state === "login"
                size: "sm"
                text: "Sign in"
                onClicked: {
                    Vpn.signIn(row.modelData.key)
                    Panels.close()
                }
            }
        }
    }

    StyledText {
        visible: Vpn.error !== ""
        width: parent.width
        wrapMode: Text.WordWrap
        text: Vpn.error
        color: Styling.colors.warning
    }
}
