import QtQuick
import QtQuick.Controls as Controls
import qs.modules.theme

Controls.Switch {
    id: root

    signal checkedEdited(bool checked)

    padding: 0
    spacing: text === "" ? 0 : Styling.spacing.tight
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
        implicitWidth: 40
        implicitHeight: 22
        x: root.leftPadding
        y: (root.height - height) / 2
        radius: height / 2
        color: root.checked ? Styling.colors.accent : Styling.colors.surfaceRaised
        border.color: Styling.colors.borderSubtle
        border.width: Styling.controls.borderWidth

        Rectangle {
            x: root.checked ? parent.width - width - 2 : 2
            anchors.verticalCenter: parent.verticalCenter
            width: 18
            height: 18
            radius: 9
            color: {
                if (!root.enabled) {
                    return Styling.colors.textDisabled
                }
                if (root.checked) {
                    return Styling.colors.accentInk
                }
                return Styling.colors.textPrimary
            }

            Behavior on x {
                NumberAnimation {
                    duration: Styling.animation.hover
                }
            }
        }
    }
}
