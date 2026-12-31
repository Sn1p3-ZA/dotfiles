import QtQuick
import Quickshell.Services.SystemTray

import qs.modules.state
import qs.modules.theme
import qs.modules.ui
import qs.services

// With no pinned icons in the settings, all are shown. Otherwise the rest fold
// behind an arrow.
Row {
    id: root

    required property var screen
    property bool expanded: false
    property bool wanted: true

    readonly property var pinned: Array.from(Config.bar.pinnedTray || [])
    readonly property var items: SystemTray.items.values
    readonly property var folded: pinned.length === 0 ? [] : items.filter(i => !pinned.includes(i.id))

    readonly property bool shown: wanted && items.length > 0
    visible: shown

    BarItem {
        visible: root.folded.length > 0
        tooltip: root.expanded ? "Show fewer icons" : `${root.folded.length} more`
        onClicked: root.expanded = !root.expanded

        IconHandler {
            iconName: root.expanded ? "chevron-right" : "chevron-left"
            iconWidth: 16
            iconHeight: 16
            iconColor: Styling.colors.textMuted
        }
    }

    Repeater {
        model: root.expanded ? root.items : root.items.filter(i => !root.folded.includes(i))

        BarItem {
            id: entry

            required property var modelData

            function openMenu() {
                if (modelData.hasMenu) {
                    Panels.openTray(modelData.menu, mapToItem(null, 0, 0).x, root.screen)
                }
            }

            tooltip: modelData.tooltipTitle || modelData.title || modelData.id
            onClicked: modelData.onlyMenu ? openMenu() : modelData.activate()
            onRightClicked: openMenu()
            onMiddleClicked: modelData.secondaryActivate()
            onScrolled: steps => modelData.scroll(steps * 120, false)

            Image {
                width: 20
                height: 20
                sourceSize.width: 40
                sourceSize.height: 40
                source: entry.modelData.icon
                fillMode: Image.PreserveAspectFit
                opacity: entry.modelData.status === SystemTrayItem.Passive ? 0.5 : 1
            }
        }
    }
}
