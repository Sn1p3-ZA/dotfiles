import QtQuick
import QtQuick.Controls as Controls
import qs.modules.theme

Controls.Button {
    id: root

    property string variant: "secondary"
    property string size: "md"

    readonly property int _controlHeight: size === "sm" ? Styling.controls.heightSmall : Styling.controls.height

    implicitHeight: variant === "icon" ? Styling.controls.iconButtonSize : _controlHeight
    implicitWidth: variant === "icon" ? Styling.controls.iconButtonSize : Math.max(implicitHeight, contentItem.implicitWidth + leftPadding + rightPadding)
    leftPadding: variant === "icon" ? 0 : Styling.controls.paddingHorizontal
    rightPadding: leftPadding
    topPadding: 0
    bottomPadding: 0

    font.family: Styling.fonts.family
    font.pixelSize: size === "sm" ? Styling.fonts.small : Styling.fonts.caption
    font.bold: variant === "primary"

    readonly property color _bgBase: {
        if (!enabled) {
            return Styling.colors.buttonSurfaceDisabled
        }
        if (variant === "primary") {
            return Styling.colors.accent
        }
        if (variant === "danger") {
            return Styling.colors.danger
        }
        if (variant === "ghost" || variant === "icon") {
            return Styling.colors.transparent
        }
        return Styling.colors.buttonSurface
    }

    readonly property color _bgActive: {
        if (variant === "primary") {
            return Styling.colors.accent
        }
        if (variant === "danger") {
            return Styling.colors.danger
        }
        if (variant === "ghost" || variant === "icon") {
            return Styling.colors.hoverHighlightStrong
        }
        return Styling.colors.surfaceRaised
    }

    contentItem: StyledText {
        text: root.text
        font: root.font
        color: {
            if (!root.enabled) {
                return Styling.colors.textDisabled
            }
            if (root.variant === "primary" || root.variant === "danger") {
                return Styling.colors.accentInk
            }
            if (root.variant === "ghost") {
                return Styling.colors.textSecondary
            }
            return Styling.colors.textPrimary
        }
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }

    background: Rectangle {
        implicitHeight: root.implicitHeight
        implicitWidth: root.implicitWidth
        radius: Styling.radii.small
        color: {
            if (!root.enabled) {
                return Styling.colors.buttonSurfaceDisabled
            }
            if (root.pressed || root.hovered) {
                return root._bgActive
            }
            return root._bgBase
        }
        border.width: root.variant === "secondary" && root.enabled ? Styling.controls.borderWidth : 0
        border.color: Styling.colors.borderSubtle

        Behavior on color {
            ColorAnimation {
                duration: Styling.animation.hover
            }
        }
    }
}
