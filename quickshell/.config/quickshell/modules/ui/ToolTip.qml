import QtQuick
import QtQuick.Controls as Controls
import qs.modules.theme

Controls.ToolTip {
    id: root

    delay: 600
    padding: Styling.spacing.section

    contentItem: StyledText {
        text: root.text
        color: Styling.colors.textPrimary
        font.pixelSize: Styling.fonts.tooltip
    }

    background: Rectangle {
        color: Styling.colors.panelBackground
        radius: Styling.radii.tooltip
        border.color: Styling.colors.borderStrong
        border.width: Styling.controls.borderWidth
    }
}
