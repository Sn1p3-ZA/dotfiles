import QtQuick

import qs.modules.theme
import qs.modules.ui
import qs.services

// Icon that mutes, slider and percentage for one PipeWire node
Item {
    id: root

    required property var node
    property string iconName: "volume-2"
    property string mutedIconName: "volume-x"
    default property alias extra: slot.data

    readonly property bool ready: !!node && node.ready && !!node.audio
    readonly property bool muted: ready && node.audio.muted

    width: parent ? parent.width : 0
    implicitHeight: Styling.controls.height
    enabled: ready

    IconButton {
        id: mute
        anchors.verticalCenter: parent.verticalCenter
        iconName: root.muted ? root.mutedIconName : root.iconName
        iconColor: root.muted ? Styling.colors.textMuted : Styling.colors.textPrimary
        onClicked: root.node.audio.muted = !root.node.audio.muted
    }

    Slider {
        anchors.left: mute.right
        anchors.leftMargin: Styling.spacing.tight
        anchors.right: percent.left
        anchors.verticalCenter: parent.verticalCenter
        opacity: root.muted ? 0.5 : 1
        to: Audio.limit
        value: root.ready ? root.node.audio.volume : 0
        onValueEdited: value => Audio.setVolume(root.node, value)

        WheelHandler {
            onWheel: event => Audio.setVolume(root.node, root.node.audio.volume + (event.angleDelta.y > 0 ? 0.05 : -0.05))
        }
    }

    StyledText {
        id: percent
        anchors.right: slot.left
        anchors.verticalCenter: parent.verticalCenter
        width: 40
        horizontalAlignment: Text.AlignRight
        text: root.ready ? Math.round(root.node.audio.volume * 100) + "%" : ""
        color: Styling.colors.textMuted
    }

    Row {
        id: slot
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        leftPadding: children.length > 0 ? Styling.spacing.tight : 0
    }
}
