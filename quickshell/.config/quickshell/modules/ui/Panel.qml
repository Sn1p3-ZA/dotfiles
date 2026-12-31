import QtQuick
import qs.modules.theme

Rectangle {
    id: root

    default property alias content: contentContainer.data
    property alias padding: contentContainer.anchors.margins

    color: Styling.colors.panelBackground
    radius: Styling.radii.panel
    implicitWidth: contentContainer.implicitWidth + padding * 2
    implicitHeight: contentContainer.implicitHeight + padding * 2

    Item {
        id: contentContainer
        anchors.fill: parent
        anchors.margins: Styling.spacing.panelInner
    }
}
