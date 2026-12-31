import QtQuick
import Quickshell.Io

import qs.modules.system
import qs.modules.theme
import qs.modules.ui
import qs.services

SettingsPage {
    id: root

    property var links: [] // [{ name, address, speed }]

    title: "Network"

    // JSON from ip, and the speed the kernel reports for wired links
    Process {
        running: true
        command: ["sh", "-c", "ip -j -4 addr; for d in /sys/class/net/*; do echo \"$(basename $d) $(cat $d/speed 2>/dev/null)\"; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n")
                const speeds = {}
                lines.slice(1).forEach(l => speeds[l.split(" ")[0]] = l.split(" ")[1])
                root.links = JSON.parse(lines[0]).filter(l => l.ifname !== "lo" && l.addr_info && l.addr_info.length > 0).map(l => ({
                    name: l.ifname,
                    address: l.addr_info[0].local,
                    speed: Number(speeds[l.ifname]) > 0 && /^e/.test(l.ifname) ? speeds[l.ifname] + " Mbit/s" : ""
                }))
            }
        }
    }

    Group {
        title: "Connections"

        Repeater {
            model: root.links

            SettingsRow {
                required property var modelData
                label: modelData.name
                description: modelData.speed

                StyledText {
                    text: modelData.address
                    color: Styling.colors.textSecondary
                }
            }
        }
    }

    Group {
        WifiPage {
            width: parent.width
        }
    }

    Group {
        title: "VPN"

        VpnPage {
            width: parent.width
        }
    }
}
