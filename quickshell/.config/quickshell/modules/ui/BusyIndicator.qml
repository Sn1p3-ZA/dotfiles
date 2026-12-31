import QtQuick
import QtQuick.Controls as Controls
import qs.modules.theme

Controls.BusyIndicator {
    id: root

    implicitWidth: 28
    implicitHeight: 28
    palette.dark: Styling.colors.accent
    palette.mid: Styling.colors.surfaceRaised
    palette.windowText: Styling.colors.accent
}
