import QtQuick
import QtQuick.Controls as Controls
import qs.modules.theme

Controls.Slider {
    id: root

    signal valueEdited(real value)

    implicitHeight: 24

    onMoved: valueEdited(value)

    background: Item {
        x: root.leftPadding
        y: (root.height - height) / 2
        width: root.availableWidth
        height: 4

        Rectangle {
            anchors.fill: parent
            radius: Styling.radii.progress
            color: Styling.colors.surfaceRaised
        }

        Rectangle {
            width: root.visualPosition * parent.width
            height: parent.height
            radius: Styling.radii.progress
            color: root.enabled ? Styling.colors.accent : Styling.colors.textDisabled
        }
    }

    handle: Rectangle {
        x: root.leftPadding + root.visualPosition * (root.availableWidth - width)
        y: (root.height - height) / 2
        width: 14
        height: 14
        radius: 7
        color: root.pressed ? Styling.colors.textSecondary : Styling.colors.textPrimary
        border.color: Styling.colors.borderSubtle
        border.width: Styling.controls.borderWidth
    }
}
