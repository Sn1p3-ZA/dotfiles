import QtQuick
import QtQuick.Controls as Controls
import qs.modules.theme

Controls.RadioButton {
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
        radius: 9
        border.width: Styling.controls.borderWidth
        border.color: root.checked ? Styling.colors.accent : Styling.colors.borderStrong
        color: Styling.colors.surfaceCard

        Rectangle {
            anchors.centerIn: parent
            width: 10
            height: 10
            radius: 5
            color: Styling.colors.accent
            visible: root.checked
        }
    }
}
