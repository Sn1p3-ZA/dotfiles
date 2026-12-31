import QtQuick
import qs.modules.theme

Item {
    id: root

    property string text: ""
    property bool highlighted: false
    property bool enabled: true

    signal clicked

    width: parent ? parent.width : implicitWidth
    implicitHeight: Styling.controls.height
    implicitWidth: label.implicitWidth + Styling.controls.paddingHorizontal * 2

    Rectangle {
        anchors.fill: parent
        radius: Styling.radii.small
        color: {
            if (!root.enabled) {
                return Styling.colors.transparent
            }
            if (root.highlighted || hover.hovered) {
                return Styling.colors.hoverHighlight
            }
            return Styling.colors.transparent
        }
    }

    StyledText {
        id: label
        anchors.fill: parent
        anchors.leftMargin: Styling.controls.paddingHorizontal
        anchors.rightMargin: Styling.controls.paddingHorizontal
        text: root.text
        color: root.enabled
            ? (root.highlighted ? Styling.colors.textPrimary : Styling.colors.textSecondary)
            : Styling.colors.textDisabled
        font.pixelSize: Styling.fonts.caption
        elide: Text.ElideRight
        verticalAlignment: Text.AlignVCenter
    }

    HoverHandler {
        id: hover
        enabled: root.enabled
    }

    TapHandler {
        enabled: root.enabled
        onTapped: root.clicked()
    }
}
