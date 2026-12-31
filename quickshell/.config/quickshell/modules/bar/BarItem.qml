import QtQuick
import Quickshell

import qs.modules.state
import qs.modules.theme
import qs.modules.ui

// One clickable thing in the bar: hover highlight, tooltip, buttons and scrolling.
Item {
    id: root

    default property alias content: holder.data
    property string tooltip: ""
    property int padding: 5

    signal clicked
    signal rightClicked
    signal middleClicked
    signal scrolled(int steps) // up is positive

    implicitWidth: holder.childrenRect.width + padding * 2
    implicitHeight: Styling.controls.iconButtonSize

    Rectangle {
        anchors.fill: parent
        radius: Styling.radii.small
        color: mouse.containsMouse ? Styling.colors.hoverHighlight : Styling.colors.transparent

        Behavior on color {
            ColorAnimation {
                duration: Styling.animation.hover
            }
        }
    }

    Item {
        id: holder
        x: root.padding
        width: childrenRect.width
        height: childrenRect.height
        anchors.verticalCenter: parent.verticalCenter
    }

    MouseArea {
        id: mouse

        // Touchpads and some mice send many small steps; 120 is one notch
        property int wheelRest: 0

        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

        onClicked: event => {
            tipDelay.stop()
            tip.visible = false
            if (event.button === Qt.LeftButton) {
                root.clicked()
            } else if (event.button === Qt.RightButton) {
                root.rightClicked()
            } else {
                root.middleClicked()
            }
        }
        onWheel: event => {
            wheelRest += event.angleDelta.y
            const steps = Math.trunc(wheelRest / 120)
            if (steps !== 0) {
                wheelRest -= steps * 120
                root.scrolled(steps)
            }
        }
        onEntered: tipDelay.restart()
        onExited: {
            wheelRest = 0
            tipDelay.stop()
            tip.visible = false
        }
    }

    Timer {
        id: tipDelay
        interval: 500
        onTriggered: tip.visible = root.tooltip !== "" && Panels.current === ""
    }

    // A separate window, because the bar's own window ends at the bar
    PopupWindow {
        id: tip

        anchor.item: root
        anchor.edges: Edges.Bottom
        anchor.gravity: Edges.Bottom
        anchor.margins.bottom: -Styling.sizes.gap
        color: "transparent"
        mask: Region {}
        implicitWidth: label.implicitWidth + Styling.spacing.panel * 2
        implicitHeight: label.implicitHeight + Styling.spacing.section * 2

        Rectangle {
            anchors.fill: parent
            color: Styling.colors.surfaceCard
            radius: Styling.radii.small
            border.width: Styling.controls.borderWidth
            border.color: Styling.colors.borderSubtle

            StyledText {
                id: label
                anchors.centerIn: parent
                text: root.tooltip
                font.pixelSize: Styling.fonts.tooltip
            }
        }
    }
}
