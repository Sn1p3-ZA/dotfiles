import QtQuick

import qs.modules.state
import qs.modules.theme
import qs.modules.ui
import qs.services

Row {
    id: root

    spacing: Styling.spacing.workspace

    Component.onCompleted: SystemStats.watchers += 1
    Component.onDestruction: SystemStats.watchers -= 1

    Repeater {
        model: [
            { name: "CPU", value: SystemStats.cpu, temp: SystemStats.cpuTemp },
            { name: "GPU", value: SystemStats.gpu, temp: SystemStats.gpuTemp },
            { name: "Memory", value: SystemStats.memory, temp: 0 },
            { name: "Disk", value: SystemStats.disk, temp: 0 }
        ]

        Column {
            id: stat

            required property var modelData

            width: (root.width - root.spacing * 3) / 4
            spacing: Styling.spacing.tight

            TapHandler {
                onTapped: Panels.page = "load"
            }

            HoverHandler {
                cursorShape: Qt.PointingHandCursor
            }

            StyledText {
                text: stat.modelData.name + (stat.modelData.temp > 0 ? `  ${stat.modelData.temp}°` : "")
                color: Styling.colors.textMuted
                font.pixelSize: Styling.fonts.small
            }

            StyledText {
                text: Math.round(stat.modelData.value * 100) + "%"
                font.pixelSize: Styling.fonts.subtitle
                font.bold: true
            }

            Rectangle {
                width: parent.width
                height: 4
                radius: Styling.radii.progress
                color: Styling.colors.buttonSurface

                Rectangle {
                    width: parent.width * Math.max(0, Math.min(1, stat.modelData.value))
                    height: parent.height
                    radius: parent.radius
                    color: stat.modelData.value > 0.9 ? Styling.colors.warning : Styling.colors.accent
                }
            }
        }
    }
}
