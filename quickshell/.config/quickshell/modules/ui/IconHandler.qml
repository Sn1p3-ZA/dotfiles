import QtQuick
import Quickshell.Widgets
import Qt5Compat.GraphicalEffects
import qs.modules.theme

Item {
    id: iconHandler
    width: iconWidth
    height: iconHeight

    property string iconName: ""
    property int iconWidth: Styling.sizes.icon
    property int iconHeight: Styling.sizes.icon
    property color iconColor: Styling.colors.textPrimary

    IconImage {
        id: iconImage
        anchors.fill: parent
        source: Qt.resolvedUrl("../../assets/icons/" + iconName + ".svg")
        visible: false
    }

    ColorOverlay {
        anchors.fill: iconImage
        source: iconImage
        color: iconColor
    }
}
