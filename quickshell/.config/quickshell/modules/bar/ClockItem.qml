import QtQuick
import Quickshell

import qs.modules.state
import qs.modules.theme
import qs.modules.ui
import qs.services

BarItem {
    id: root

    required property var screen
    required property bool full

    padding: 10
    onClicked: Panels.toggle("calendar", screen)
    tooltip: full && Config.bar.showDate ? "" : Time.date
    onRightClicked: Quickshell.execDetached(["wl-copy", Qt.formatDate(Time.now, "yyyy-MM-dd")])

    Row {
        spacing: Styling.spacing.panel

        StyledText {
            visible: root.full && Config.bar.showDate
            text: Time.date
            color: Styling.colors.textSecondary
            font.pixelSize: Styling.fonts.bar
        }

        StyledText {
            text: Time.time
            font.pixelSize: Styling.fonts.bar
            font.bold: true
        }

        StyledText {
            visible: Timers.list.length > 0
            text: Timers.list.length > 0 ? Timers.left(Timers.list[0]) : ""
            color: Styling.colors.accent
            font.pixelSize: Styling.fonts.bar
        }
    }
}
