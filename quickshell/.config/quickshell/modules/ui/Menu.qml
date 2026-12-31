import QtQuick
import qs.modules.theme

Rectangle {
    id: root

    default property alias content: menuColumn.data
    property alias column: menuColumn
    property int maxHeight: 400

    implicitWidth: 220
    implicitHeight: Math.min(menuColumn.implicitHeight + Styling.spacing.section * 2, maxHeight)
    clip: true
    color: Styling.colors.panelBackground
    radius: Styling.radii.menu
    border.color: Styling.colors.borderSubtle
    border.width: Styling.controls.borderWidth

    Column {
        id: menuColumn
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: Styling.spacing.tight + 2
        spacing: 2
    }
}
