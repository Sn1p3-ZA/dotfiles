import QtQuick

import qs.modules.theme
import qs.modules.ui

// A list row with an optional icon, a detail on the right and a tick when chosen
Rectangle {
    id: root

    property string text: ""
    property string detail: ""
    property string iconName: ""
    property bool chosen: false
    default property alias extra: slot.data

    signal clicked

    width: parent ? parent.width : 0
    implicitHeight: Styling.controls.height
    radius: Styling.radii.small
    color: mouse.containsMouse ? Styling.colors.hoverHighlight : "transparent"

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.clicked()
    }

    IconHandler {
        id: icon
        visible: root.iconName !== "" || root.chosen
        anchors.left: parent.left
        anchors.leftMargin: Styling.spacing.section
        anchors.verticalCenter: parent.verticalCenter
        iconName: root.iconName || "check"
        iconWidth: 16
        iconHeight: 16
        iconColor: root.chosen ? Styling.colors.accent : Styling.colors.textPrimary
    }

    StyledText {
        anchors.left: icon.right
        anchors.leftMargin: Styling.spacing.workspace
        anchors.right: detail.left
        anchors.rightMargin: Styling.spacing.section
        anchors.verticalCenter: parent.verticalCenter
        text: root.text
        font.pixelSize: Styling.fonts.subtitle
        font.bold: root.chosen
        elide: Text.ElideRight
    }

    StyledText {
        id: detail
        anchors.right: slot.left
        anchors.rightMargin: Styling.spacing.section
        anchors.verticalCenter: parent.verticalCenter
        text: root.detail
        color: Styling.colors.textMuted
    }

    Row {
        id: slot
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
    }
}
