import QtQuick
import Quickshell.Hyprland

import qs.modules.state
import qs.modules.theme
import qs.modules.ui

// The focused window's title. Empty while another monitor has the focus.
BarItem {
    id: root

    required property var screen
    required property var monitor
    property real maxWidth: 480

    readonly property var window: {
        const top = Hyprland.activeToplevel
        return top && monitor && top.monitor === monitor && top.workspace === monitor.activeWorkspace ? top : null
    }
    readonly property bool hasWindow: window !== null && window.title !== ""

    tooltip: title.truncated ? title.text : ""
    onClicked: Panels.overviewRequested()
    onRightClicked: Panels.openWindowMenu(window.address, mapToItem(null, 0, 0).x, screen)

    StyledText {
        id: title
        width: Math.max(0, Math.min(implicitWidth, root.maxWidth - root.padding * 2))
        text: root.window ? root.window.title : ""
        color: Styling.colors.textSecondary
        font.pixelSize: Styling.fonts.subtitle
        elide: Text.ElideRight
    }
}
