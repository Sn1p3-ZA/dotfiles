import QtQuick
import QtQuick.Controls as Controls
import qs.modules.theme

Controls.ProgressBar {
    id: root

    implicitHeight: 6
    implicitWidth: 120

    background: Rectangle {
        implicitHeight: 6
        color: Styling.colors.surfaceRaised
        radius: Styling.radii.progress
    }

    contentItem: Item {
        implicitHeight: 6

        Rectangle {
            id: fill
            height: parent.height
            radius: Styling.radii.progress
            color: Styling.colors.accent
            width: root.indeterminate ? parent.width * 0.35 : root.visualPosition * parent.width

            SequentialAnimation on opacity {
                running: root.indeterminate && root.visible
                loops: Animation.Infinite
                NumberAnimation { from: 0.4; to: 1; duration: 600 }
                NumberAnimation { from: 1; to: 0.4; duration: 600 }
            }

            NumberAnimation on x {
                running: root.indeterminate && root.visible
                from: 0
                to: 80
                duration: 1000
                loops: Animation.Infinite
                easing.type: Easing.InOutSine
            }
        }
    }
}
