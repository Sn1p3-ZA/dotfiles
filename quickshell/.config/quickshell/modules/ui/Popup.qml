import QtQuick
import QtQuick.Controls as Controls
import qs.modules.theme

Controls.Popup {
    id: root

    padding: Styling.spacing.panelInner

    background: Rectangle {
        color: Styling.colors.surfaceCard
        radius: Styling.radii.panel
        border.color: Styling.colors.borderSubtle
        border.width: Styling.controls.borderWidth
    }
}
