import QtQuick
import QtQuick.Controls as Controls
import qs.modules.theme

Controls.TabButton {
    id: root

    implicitHeight: Styling.controls.height
    padding: Styling.controls.paddingHorizontal

    contentItem: StyledText {
        text: root.text
        color: root.checked ? Styling.colors.accent : Styling.colors.textMuted
        font.pixelSize: Styling.fonts.caption
        font.bold: root.checked
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }

    background: Rectangle {
        color: root.hovered ? Styling.colors.hoverHighlight : Styling.colors.transparent
        radius: Styling.radii.small

        Rectangle {
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width * 0.75
            height: 2
            radius: 1
            color: Styling.colors.accent
            visible: root.checked
        }

        Behavior on color {
            ColorAnimation {
                duration: Styling.animation.hover
            }
        }
    }
}
