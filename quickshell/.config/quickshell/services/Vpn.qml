pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// VPN states are "on", "off", "login" (signed out) or "missing".
// They are read only when something asks, by calling refresh().
Singleton {
    id: root

    property string tailscale: "missing"
    property string netbird: "missing"
    property string zerotier: "missing"
    property string error: ""
    readonly property bool busy: change.running

    readonly property var active: [["Tailscale", tailscale], ["NetBird", netbird], ["ZeroTier", zerotier]]
        .filter(v => v[1] === "on").map(v => v[0])

    function refresh() {
        tailscaleStatus.running = true
        netbirdStatus.running = true
        interfaces.running = true
    }

    function toggle(name) {
        error = ""
        const verb = root[name] === "on" ? "down" : "up"
        change.app = name
        change.command = name === "tailscale" && verb === "up" ? ["tailscale", "up", "--timeout=15s"] : [name, verb]
        change.running = true
    }

    function signIn(name) {
        // Tailscale needs root for this, and also for letting this user switch it
        // on and off afterwards. NetBird opens the browser by itself.
        Quickshell.execDetached(name === "tailscale"
            ? ["kitty", "--hold", "sh", "-c", "sudo tailscale up --operator=\"$USER\""]
            : ["netbird", "up"])
    }

    function parse(text, key) {
        try {
            return JSON.parse(text)[key] || ""
        } catch (e) {
            return ""
        }
    }

    function stateFrom(value) {
        if (value === "") {
            return "missing"
        }
        if (/^(Running|Connected)$/.test(value)) {
            return "on"
        }
        return /Login|SessionExpired/.test(value) ? "login" : "off"
    }

    Process {
        id: tailscaleStatus
        command: ["tailscale", "status", "--json"]
        stdout: StdioCollector {
            onStreamFinished: root.tailscale = root.stateFrom(root.parse(text, "BackendState"))
        }
    }

    Process {
        id: netbirdStatus
        command: ["netbird", "status", "--json"]
        stdout: StdioCollector {
            onStreamFinished: root.netbird = root.stateFrom(root.parse(text, "daemonStatus"))
        }
    }

    // zerotier-cli needs root, but its network interfaces are visible
    Process {
        id: interfaces
        command: ["ls", "/sys/class/net"]
        stdout: StdioCollector {
            onStreamFinished: root.zerotier = /^zt/m.test(text) ? "on" : "off"
        }
    }

    Process {
        id: change
        property string app: ""
        stderr: StdioCollector {
            id: problem
        }
        onExited: code => {
            if (code !== 0) {
                root.error = /denied|operator|permission/i.test(problem.text)
                    ? "Tailscale only lets root do this. Run once: sudo tailscale set --operator=$USER"
                    : problem.text.trim().split("\n")[0] || `${app} failed`
            }
            root.refresh()
        }
    }
}
