import QtQuick

import qs.modules.theme
import qs.modules.ui

SettingsRow {
    id: root

    property alias from: slider.from
    property alias to: slider.to
    property alias step: slider.stepSize
    property real value: 0
    property var show: v => String(v) // how to write the value

    signal edited(real value)

    Row {
        spacing: Styling.spacing.panel

        Slider {
            id: slider
            width: 180
            anchors.verticalCenter: parent.verticalCenter
            value: root.value
            snapMode: Slider.SnapAlways
            onValueEdited: v => root.edited(Math.round(v / stepSize) * stepSize)
        }

        StyledText {
            width: 64
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignRight
            text: root.show(root.value)
            color: Styling.colors.textMuted
        }
    }
}
