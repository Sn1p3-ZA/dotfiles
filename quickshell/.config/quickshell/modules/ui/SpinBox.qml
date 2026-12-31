import QtQuick
import QtQuick.Controls as Controls
import qs.modules.theme

Controls.SpinBox {
    id: root

    signal valueEdited(int value)

    implicitHeight: Styling.controls.height
    font.family: Styling.fonts.family
    font.pixelSize: Styling.fonts.caption

    onValueModified: valueEdited(value)

    contentItem: TextInput {
        text: root.textFromValue(root.value, root.locale)
        font: root.font
        color: root.enabled ? Styling.colors.textPrimary : Styling.colors.textDisabled
        selectionColor: Styling.colors.accent
        selectedTextColor: Styling.colors.accentInk
        horizontalAlignment: Qt.AlignHCenter
        verticalAlignment: Qt.AlignVCenter
        readOnly: !root.editable
        validator: root.validator
        inputMethodHints: Qt.ImhFormattedNumbersOnly
    }

    up.indicator: Rectangle {
        x: root.mirrored ? 0 : parent.width - width
        height: parent.height
        width: 24
        color: root.up.pressed ? Styling.colors.surfaceRaised : Styling.colors.buttonSurface
        border.color: Styling.colors.borderSubtle
        border.width: Styling.controls.borderWidth
        radius: Styling.radii.small

        StyledText {
            anchors.centerIn: parent
            text: "+"
            color: Styling.colors.textPrimary
            font.pixelSize: Styling.fonts.caption
        }
    }

    down.indicator: Rectangle {
        x: root.mirrored ? parent.width - width : 0
        height: parent.height
        width: 24
        color: root.down.pressed ? Styling.colors.surfaceRaised : Styling.colors.buttonSurface
        border.color: Styling.colors.borderSubtle
        border.width: Styling.controls.borderWidth
        radius: Styling.radii.small

        StyledText {
            anchors.centerIn: parent
            text: "−"
            color: Styling.colors.textPrimary
            font.pixelSize: Styling.fonts.caption
        }
    }

    background: Rectangle {
        implicitHeight: Styling.controls.height
        color: Styling.colors.surfaceCard
        radius: Styling.radii.small
        border.color: Styling.colors.borderSubtle
        border.width: Styling.controls.borderWidth
    }
}
