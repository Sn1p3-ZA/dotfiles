pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Processor, graphics, memory and disk use. Reads nothing unless "active".
Singleton {
    id: root

    property int watchers: 0 // whatever shows the numbers adds itself here
    readonly property bool active: watchers > 0

    property real cpu: 0
    property real gpu: 0
    property real memory: 0
    property real disk: 0
    property int cpuTemp: 0
    property int gpuTemp: 0
    property var previous: null
    property var history: ({ cpu: [], gpu: [], memory: [] }) // the last 60 readings

    Timer {
        interval: 2000
        running: root.active
        repeat: true
        triggeredOnStart: true
        onTriggered: reader.running = true
    }

    onActiveChanged: {
        previous = null
        history = { cpu: [], gpu: [], memory: [] }
    }

    Process {
        id: reader
        // With two graphics cards, the one with the most memory is the real one
        command: ["sh", "-c", `
            echo "stat $(head -n1 /proc/stat)"
            awk '/^MemTotal/{t=$2} /^MemAvailable/{print "memory", 1-$2/t}' /proc/meminfo
            echo "disk $(df --output=pcent / | tr -dc 0-9)"
            most=0
            for d in /sys/class/drm/card?/device; do
                size=$(cat "$d/mem_info_vram_total" 2>/dev/null || echo 0)
                [ "$size" -gt "$most" ] && most=$size && card=$d
            done
            [ -n "$card" ] && echo "gpu $(cat "$card/gpu_busy_percent")" && echo "gputemp $(cat "$card"/hwmon/hwmon*/temp1_input | head -n1)"
            for h in /sys/class/hwmon/*; do
                case $(cat "$h/name") in k10temp|coretemp) echo "cputemp $(cat "$h/temp1_input")";; esac
            done`]
        stdout: StdioCollector {
            onStreamFinished: {
                const first = root.previous === null
                root.read(text)
                if (!first) {
                    const add = (list, value) => list.concat([value]).slice(-60)
                    root.history = { cpu: add(root.history.cpu, root.cpu), gpu: add(root.history.gpu, root.gpu), memory: add(root.history.memory, root.memory) }
                }
            }
        }
    }

    function read(text) {
        for (const line of text.split("\n")) {
            const parts = line.trim().split(/\s+/)
            const value = Number(parts[1])
            if (parts[0] === "stat") {
                const ticks = parts.slice(2).map(Number)
                const now = { idle: ticks[3] + ticks[4], total: ticks.slice(0, 8).reduce((a, b) => a + b, 0) }
                if (previous && now.total > previous.total) {
                    cpu = 1 - (now.idle - previous.idle) / (now.total - previous.total)
                }
                previous = now
            } else if (parts[0] === "memory") {
                memory = value
            } else if (parts[0] === "disk") {
                disk = value / 100
            } else if (parts[0] === "gpu") {
                gpu = value / 100
            } else if (parts[0] === "gputemp") {
                gpuTemp = Math.round(value / 1000)
            } else if (parts[0] === "cputemp") {
                cpuTemp = Math.round(value / 1000)
            }
        }
    }
}
