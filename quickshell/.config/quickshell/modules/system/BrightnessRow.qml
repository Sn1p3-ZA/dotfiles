import QtQuick

import qs.modules.theme
import qs.modules.ui

Item {
    id: root

    property int level: 0
    default property alias extra: slot.data

    signal edited(int value)

    width: parent ? parent.width : 0
    implicitHeight: Styling.controls.height

    IconHandler {
        id: icon
        x: 5
        anchors.verticalCenter: parent.verticalCenter
        iconName: "sun"
    }

    Slider {
        anchors.left: parent.left
        anchors.leftMargin: 34
        anchors.right: percent.left
        anchors.verticalCenter: parent.verticalCenter
        from: 0
        to: 100
        stepSize: 1
        value: root.level
        onValueEdited: v => root.edited(Math.round(v))

        WheelHandler {
            onWheel: event => root.edited(root.level + (event.angleDelta.y > 0 ? 5 : -5))
        }
    }

    StyledText {
        id: percent
        anchors.right: slot.left
        anchors.verticalCenter: parent.verticalCenter
        width: 40
        horizontalAlignment: Text.AlignRight
        text: root.level + "%"
        color: Styling.colors.textMuted
    }

    Row {
        id: slot
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        leftPadding: children.length > 0 ? Styling.spacing.tight : 0
    }
}
