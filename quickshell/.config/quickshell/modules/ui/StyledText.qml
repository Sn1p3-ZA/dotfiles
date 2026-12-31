import QtQuick
import qs.modules.theme

// Use this instead of Text, so the font setting reaches everything.
Text {
    // Window titles and song names must never be read as HTML
    textFormat: Text.PlainText
    color: Styling.colors.textPrimary
    font.family: Styling.fonts.family
    font.pixelSize: Styling.fonts.caption
}
