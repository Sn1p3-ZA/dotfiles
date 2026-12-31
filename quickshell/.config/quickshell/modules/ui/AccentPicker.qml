import QtQuick
import qs.modules.theme
import qs.services

// Preset swatches plus a field for any hex colour. Applies immediately.
Column {
    id: root

    readonly property var presets: [Palettes.current.accent].concat(["#6aa84f", "#4fa89b", "#5b8fd6", "#9a7fd1", "#cf7aa0", "#d0705f", "#d08a45", "#c9a227"].filter(c => c !== Palettes.current.accent))
    property bool invalid: false

    spacing: Styling.spacing.workspace

    function apply(value) {
        invalid = !Config.setAccent(value)
    }

    Label {
        text: "Accent colour"
    }

    Row {
        spacing: Styling.spacing.workspace

        Repeater {
            model: root.presets

            Rectangle {
                id: swatch
                required property string modelData
                readonly property bool selected: Qt.colorEqual(Styling.colors.accent, modelData)

                width: 28
                height: 28
                radius: Styling.radii.small
                color: modelData
                border.width: selected || hover.hovered ? 2 : 0
                border.color: selected ? Styling.colors.textPrimary : Styling.colors.textMuted

                IconHandler {
                    anchors.centerIn: parent
                    visible: swatch.selected
                    iconName: "check"
                    iconWidth: 16
                    iconHeight: 16
                    iconColor: Styling.inkOn(swatch.color)
                }

                HoverHandler {
                    id: hover
                    cursorShape: Qt.PointingHandCursor
                }

                TapHandler {
                    onTapped: root.apply(swatch.modelData)
                }
            }
        }
    }

    TextField {
        id: hexField
        width: parent.width
        error: root.invalid
        placeholderText: "#6aa84f"
        maximumLength: 7
        onAccepted: root.apply(text)
        onValueEdited: root.invalid = false

        // Follow the setting, except while the user is typing
        Binding on text {
            when: !hexField.activeFocus && !root.invalid
            value: Styling.hex(Styling.colors.accent)
        }
    }

    StyledText {
        width: parent.width
        wrapMode: Text.WordWrap
        font.pixelSize: Styling.fonts.small
        color: root.invalid ? Styling.colors.danger : Styling.colors.textMuted
        text: {
            if (root.invalid) {
                return "Use six hex digits, like #6aa84f"
            }
            if (Styling.contrast(Styling.colors.accent, Styling.colors.panelBackground) < 3) {
                return "This colour is hard to see on the dark background"
            }
            return "Type a hex colour and press Enter"
        }
    }
}
