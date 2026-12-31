import QtQuick
import QtQuick.Controls as Controls
import qs.modules.theme

Controls.TextField {
    id: root

    property bool error: false
    readonly property string value: text
    signal valueEdited(string value)

    implicitHeight: Styling.controls.height
    leftPadding: Styling.controls.paddingHorizontal
    rightPadding: leftPadding
    color: enabled ? Styling.colors.textPrimary : Styling.colors.textDisabled
    placeholderTextColor: Styling.colors.placeholder
    selectionColor: Styling.colors.accent
    selectedTextColor: Styling.colors.accentInk
    font.family: Styling.fonts.family
    font.pixelSize: Styling.fonts.caption

    onTextEdited: valueEdited(text)

    background: Rectangle {
        implicitHeight: Styling.controls.height
        color: root.enabled ? Styling.colors.surfaceCard : Styling.colors.buttonSurfaceDisabled
        radius: Styling.radii.small
        border.width: Styling.controls.borderWidth
        border.color: {
            if (!root.enabled) {
                return Styling.colors.buttonBorderDisabled
            }
            if (root.error) {
                return Styling.colors.borderError
            }
            if (root.activeFocus) {
                return Styling.colors.borderStrong
            }
            return Styling.colors.borderSubtle
        }

        Behavior on border.color {
            ColorAnimation {
                duration: Styling.animation.hoverFast
            }
        }
    }
}
