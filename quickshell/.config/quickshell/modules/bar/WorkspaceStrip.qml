import QtQuick
import Quickshell.Hyprland

import qs.modules.theme
import qs.modules.ui
import qs.services

// This monitor's own workspaces, plus any other that happens to be open on it.
Row {
    id: root

    required property var screen
    required property var monitor

    readonly property int activeId: monitor && monitor.activeWorkspace ? monitor.activeWorkspace.id : -1
    readonly property var ids: {
        const own = Monitors.workspacesFor(screen.name)
        const here = Hyprland.workspaces.values.filter(w => w.id > 0 && w.monitor === monitor).map(w => w.id)
        return own.concat(here.filter(id => !own.includes(id))).sort((a, b) => a - b)
    }

    spacing: 2

    function focusWorkspace(id) {
        Hyprland.dispatch(`hl.dsp.focus({ workspace = ${id} })`)
    }

    function step(steps) {
        const index = ids.indexOf(activeId)
        const next = Math.max(0, Math.min(ids.length - 1, index - steps))
        if (next !== index) {
            focusWorkspace(ids[next])
        }
    }

    Repeater {
        model: root.ids

        BarItem {
            id: item

            required property int modelData
            readonly property var workspace: Hyprland.workspaces.values.find(w => w.id === modelData) || null
            readonly property bool active: root.activeId === modelData
            readonly property bool urgent: !!workspace && workspace.urgent && !active
            readonly property bool occupied: !!workspace && workspace.toplevels.values.length > 0
            // The active workspace on the monitor you are using
            readonly property bool focused: active && !!root.monitor && root.monitor.focused

            padding: 0
            implicitWidth: 28
            tooltip: urgent ? `Workspace ${modelData} needs attention` : ""
            onClicked: root.focusWorkspace(modelData)
            onScrolled: steps => root.step(steps)

            Rectangle {
                width: 28
                height: 28
                radius: Styling.radii.small
                color: item.focused ? Styling.colors.accent
                    : item.active ? Styling.colors.buttonSurface
                    : Styling.colors.transparent
                border.width: item.urgent ? 2 : 0
                border.color: Styling.colors.warning

                StyledText {
                    anchors.centerIn: parent
                    text: item.modelData
                    font.pixelSize: Styling.fonts.workspace
                    font.bold: item.active
                    color: {
                        if (item.focused) {
                            return Styling.colors.accentInk
                        }
                        if (item.active || item.urgent) {
                            return Styling.colors.textPrimary
                        }
                        return item.occupied ? Styling.colors.textSecondary : Styling.colors.textInactive
                    }
                }

                // Has windows
                Rectangle {
                    visible: item.occupied && !item.active
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 2
                    width: 4
                    height: 4
                    radius: 2
                    color: Styling.colors.textMuted
                }
            }
        }
    }
}
