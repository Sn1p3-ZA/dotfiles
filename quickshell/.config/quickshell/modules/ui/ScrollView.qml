import QtQuick
import QtQuick.Controls as Controls
import qs.modules.theme

Controls.ScrollView {
    id: root

    clip: true
    padding: 0

    ScrollBar.vertical: Controls.ScrollBar {
        policy: ScrollBar.AsNeeded
        implicitWidth: 8

        contentItem: Rectangle {
            implicitWidth: 6
            radius: Styling.radii.progress
            color: parent.pressed ? Styling.colors.textMuted : Styling.colors.surfaceRow
        }

        background: Rectangle {
            color: Styling.colors.transparent
        }
    }

    ScrollBar.horizontal: Controls.ScrollBar {
        policy: ScrollBar.AsNeeded
        implicitHeight: 8

        contentItem: Rectangle {
            implicitHeight: 6
            radius: Styling.radii.progress
            color: parent.pressed ? Styling.colors.textMuted : Styling.colors.surfaceRow
        }

        background: Rectangle {
            color: Styling.colors.transparent
        }
    }
}
