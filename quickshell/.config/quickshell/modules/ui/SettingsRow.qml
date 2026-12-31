import QtQuick
import qs.modules.theme

Item {
    id: root

    property string label: ""
    property string description: ""
    default property alias control: controlSlot.data

    width: parent ? parent.width : implicitWidth
    implicitHeight: Math.max(labelCol.implicitHeight, controlSlot.height, Styling.controls.height)

    Column {
        id: labelCol
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        anchors.right: controlSlot.left
        anchors.rightMargin: Styling.spacing.panel
        spacing: 2

        Label {
            text: root.label
            width: parent.width
            elide: Text.ElideRight
        }

        Label {
            visible: root.description !== ""
            variant: "muted"
            text: root.description
            width: parent.width
            wrapMode: Text.WordWrap
            font.pixelSize: Styling.fonts.small
        }
    }

    Row {
        id: controlSlot
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
    }
}
