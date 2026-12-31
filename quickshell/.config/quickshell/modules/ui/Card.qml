import QtQuick
import qs.modules.theme

Rectangle {
    id: root

    default property alias content: contentContainer.data
    property alias padding: contentContainer.anchors.margins
    property bool bordered: true
    property bool elevated: false

    color: elevated ? Styling.colors.surfaceRaised : Styling.colors.surfaceCard
    radius: Styling.radii.card
    border.width: bordered ? Styling.controls.borderWidth : 0
    border.color: Styling.colors.borderSubtle
    implicitWidth: contentContainer.childrenRect.width + contentContainer.anchors.margins * 2
    implicitHeight: contentContainer.childrenRect.height + contentContainer.anchors.margins * 2

    Item {
        id: contentContainer
        anchors.fill: parent
        anchors.margins: Styling.spacing.panelInner
    }
}
