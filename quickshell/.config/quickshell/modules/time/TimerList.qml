import QtQuick

import qs.modules.theme
import qs.modules.ui
import qs.services

Column {
    id: root

    spacing: Styling.spacing.workspace

    StyledText {
        text: "Timers"
        color: Styling.colors.textMuted
    }

    Repeater {
        model: Timers.list

        SettingsRow {
            id: timer

            required property var modelData
            label: modelData.name

            Row {
                spacing: Styling.spacing.section

                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Timers.left(timer.modelData)
                    font.pixelSize: Styling.fonts.bar
                    font.bold: true
                }

                IconButton {
                    iconName: "x"
                    iconWidth: 16
                    iconHeight: 16
                    onClicked: Timers.cancel(timer.modelData.id)
                }
            }
        }
    }

    Row {
        id: starts
        width: parent.width
        spacing: Styling.spacing.section

        Repeater {
            model: [5, 10, 25, 60]

            Button {
                required property int modelData
                width: 56
                leftPadding: 4
                size: "sm"
                text: modelData + " min"
                onClicked: Timers.start(modelData)
            }
        }

        TextField {
            width: starts.width - (56 + starts.spacing) * 4
            height: Styling.controls.heightSmall
            placeholderText: "Minutes, name"
            onValueEdited: error = false
            onAccepted: {
                // "12 tea" or "12, tea"
                const match = /^(\d+(?:\.\d+)?)[\s,]*(.*)$/.exec(text.trim())
                const minutes = match ? Number(match[1]) : 0
                error = !(minutes > 0 && minutes <= 1440)
                if (!error) {
                    Timers.start(minutes, match[2].trim())
                    text = ""
                }
            }
        }
    }
}
