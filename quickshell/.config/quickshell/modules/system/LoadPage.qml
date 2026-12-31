import QtQuick
import Quickshell.Io

import qs.modules.theme
import qs.modules.ui
import qs.services

// Graphs of the last two minutes, and the busiest programs
Column {
    id: root

    property var busiest: [] // [{ name, cpu, memory }]

    spacing: Styling.spacing.panelInner

    Component.onCompleted: SystemStats.watchers += 1
    Component.onDestruction: SystemStats.watchers -= 1

    PageHeader {
        title: "System"
        settingsPage: "about"
    }

    Graph {
        title: "Processor"
        detail: `${Math.round(SystemStats.cpu * 100)}%, ${SystemStats.cpuTemp}°`
        values: SystemStats.history.cpu
    }

    Graph {
        title: "Graphics"
        detail: `${Math.round(SystemStats.gpu * 100)}%, ${SystemStats.gpuTemp}°`
        values: SystemStats.history.gpu
    }

    Graph {
        title: "Memory"
        detail: `${Math.round(SystemStats.memory * 100)}%`
        values: SystemStats.history.memory
    }

    StyledText {
        text: "Busiest programs"
        font.bold: true
    }

    // The first reading counts since each program started, so the second is used
    Process {
        id: top
        command: ["sh", "-c", "LC_ALL=C top -b -n 2 -d 1 -o %CPU -w 200 | awk '/^top/{n++} n==2 && $1 ~ /^[0-9]+$/ {print $9, $10, $12}' | head -n 40"]
        stdout: StdioCollector {
            onStreamFinished: {
                const sums = {}
                for (const line of text.split("\n")) {
                    const parts = line.split(" ")
                    if (parts.length === 3 && parts[2] !== "top") {
                        const sum = sums[parts[2]] || (sums[parts[2]] = { name: parts[2], cpu: 0, memory: 0 })
                        sum.cpu += Number(parts[0])
                        sum.memory += Number(parts[1])
                    }
                }
                root.busiest = Object.values(sums).sort((a, b) => b.cpu - a.cpu).slice(0, 5)
            }
        }
    }

    Timer {
        interval: 3000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: top.running = true
    }

    Column {
        width: parent.width
        spacing: Styling.spacing.tight

        StyledText {
            visible: root.busiest.length === 0
            text: "Measuring…"
            color: Styling.colors.textMuted
        }

        Repeater {
            model: root.busiest

            Item {
                id: line

                required property var modelData

                width: root.width
                height: 20

                StyledText {
                    text: line.modelData.name
                }

                StyledText {
                    anchors.right: parent.right
                    anchors.rightMargin: 90
                    text: Math.round(line.modelData.cpu) + "% of a core"
                    color: Styling.colors.textMuted
                }

                StyledText {
                    anchors.right: parent.right
                    text: line.modelData.memory.toFixed(1) + "% RAM"
                    color: Styling.colors.textMuted
                }
            }
        }
    }
}
