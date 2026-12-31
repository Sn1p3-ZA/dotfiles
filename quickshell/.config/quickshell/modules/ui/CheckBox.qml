import QtQuick
import QtQuick.Controls as Controls
import qs.modules.theme

Controls.CheckBox {
    id: root

    signal checkedEdited(bool checked)

    spacing: Styling.spacing.tight
    font.family: Styling.fonts.family
    font.pixelSize: Styling.fonts.caption

    onToggled: checkedEdited(checked)

    contentItem: StyledText {
        text: root.text
        font: root.font
        color: root.enabled ? Styling.colors.textPrimary : Styling.colors.textDisabled
        leftPadding: root.indicator.width + root.spacing
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }

    indicator: Rectangle {
        implicitWidth: 18
        implicitHeight: 18
        x: root.leftPadding
        y: (root.height - height) / 2
        radius: Styling.radii.block
        border.width: Styling.controls.borderWidth
        border.color: root.checked ? Styling.colors.accent : Styling.colors.borderStrong
        color: root.checked ? Styling.colors.accent : Styling.colors.surfaceCard

        IconHandler {
            anchors.centerIn: parent
            iconName: "check"
            iconWidth: 14
            iconHeight: 14
            iconColor: Styling.colors.accentInk
            visible: root.checked
        }
    }
}
