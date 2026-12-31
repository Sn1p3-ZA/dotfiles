import QtQuick

import qs.modules.theme
import qs.modules.ui

// A quick toggle. With "expandable", the arrow opens a page with the details.
Rectangle {
    id: root

    property string iconName: ""
    property string title: ""
    property string status: ""
    property bool on: false
    property bool expandable: false

    signal toggled
    signal expanded

    readonly property color ink: on ? Styling.colors.accentInk : Styling.colors.textPrimary

    implicitHeight: 52
    radius: Styling.radii.card
    color: on ? Styling.colors.accent : main.containsMouse ? Styling.colors.surfaceRaised : Styling.colors.surfaceCard

    Behavior on color {
        ColorAnimation {
            duration: Styling.animation.hover
        }
    }

    MouseArea {
        id: main
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.toggled()
    }

    IconHandler {
        id: icon
        anchors.left: parent.left
        anchors.leftMargin: Styling.spacing.panelInner
        anchors.verticalCenter: parent.verticalCenter
        iconName: root.iconName
        iconColor: root.ink
    }

    Column {
        anchors.left: icon.right
        anchors.leftMargin: Styling.spacing.panel
        anchors.right: root.expandable ? arrow.left : parent.right
        anchors.rightMargin: Styling.spacing.tight
        anchors.verticalCenter: parent.verticalCenter

        StyledText {
            width: parent.width
            text: root.title
            color: root.ink
            font.pixelSize: Styling.fonts.subtitle
            font.bold: true
            elide: Text.ElideRight
        }

        StyledText {
            width: parent.width
            visible: text !== ""
            text: root.status
            color: root.on ? root.ink : Styling.colors.textMuted
            font.pixelSize: Styling.fonts.small
            elide: Text.ElideRight
        }
    }

    Rectangle {
        id: arrow
        visible: root.expandable
        anchors.right: parent.right
        width: 34
        height: parent.height
        radius: root.radius
        color: more.containsMouse ? Styling.colors.hoverHighlightStrong : "transparent"

        IconHandler {
            anchors.centerIn: parent
            iconName: "chevron-right"
            iconWidth: 16
            iconHeight: 16
            iconColor: root.ink
        }

        MouseArea {
            id: more
            anchors.fill: parent
            hoverEnabled: true
            onClicked: root.expanded()
        }
    }
}
