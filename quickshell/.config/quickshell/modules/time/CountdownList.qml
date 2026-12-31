import QtQuick

import qs.modules.theme
import qs.modules.ui
import qs.services

Column {
    id: root

    spacing: Styling.spacing.workspace

    StyledText {
        text: "Countdowns"
        color: Styling.colors.textMuted
    }

    Repeater {
        model: Countdowns.list

        SettingsRow {
            id: countdown

            required property var modelData
            label: modelData.name

            Row {
                spacing: Styling.spacing.section

                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Countdowns.describe(countdown.modelData)
                    font.pixelSize: Styling.fonts.bar
                    font.bold: true
                }

                IconButton {
                    iconName: "x"
                    iconWidth: 16
                    iconHeight: 16
                    onClicked: Countdowns.remove(countdown.modelData.id)
                }
            }
        }
    }

    TextField {
        width: parent.width
        height: Styling.controls.heightSmall
        placeholderText: "Name and date, such as Holiday 12 jan"
        onValueEdited: error = false
        onAccepted: {
            error = !Countdowns.add(text)
            if (!error) {
                text = ""
            }
        }
    }
}
