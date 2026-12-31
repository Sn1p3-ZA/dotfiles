import QtQuick
import qs.modules.theme

StyledText {
    id: root

    property string variant: "caption"

    font.pixelSize: {
        if (variant === "title") {
            return Styling.fonts.title
        }
        if (variant === "section") {
            return Styling.fonts.section
        }
        if (variant === "muted") {
            return Styling.fonts.caption
        }
        return Styling.fonts.caption
    }
    font.bold: variant === "title" || variant === "section"
    color: {
        if (variant === "muted") {
            return Styling.colors.textMuted
        }
        if (variant === "section") {
            return Styling.colors.textPrimary
        }
        return Styling.colors.textPrimary
    }
}
