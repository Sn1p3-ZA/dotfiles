import QtQuick
import QtQuick.Controls as Controls
import qs.modules.theme

Controls.TabBar {
    id: root

    spacing: Styling.spacing.tight
    padding: 0
    background: Rectangle {
        color: Styling.colors.transparent
    }
}
