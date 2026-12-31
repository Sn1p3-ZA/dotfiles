import QtQuick
import QtQuick.Controls as Controls
import qs.modules.theme

Controls.TextArea {
    id: root

    property bool error: false
    readonly property string value: text
    signal valueEdited(string value)

    implicitHeight: Math.max(Styling.controls.height * 2, contentHeight + topPadding + bottomPadding)
    leftPadding: Styling.controls.paddingHorizontal
    rightPadding: leftPadding
    topPadding: Styling.spacing.tight
    bottomPadding: topPadding
    color: enabled ? Styling.colors.textPrimary : Styling.colors.textDisabled
    placeholderTextColor: Styling.colors.placeholder
    selectionColor: Styling.colors.accent
    selectedTextColor: Styling.colors.accentInk
    font.family: Styling.fonts.family
    font.pixelSize: Styling.fonts.caption

    onTextChanged: {
        if (activeFocus) {
            valueEdited(text)
        }
    }

    background: Rectangle {
        implicitHeight: root.implicitHeight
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
