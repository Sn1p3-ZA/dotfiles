import QtQuick

import qs.modules.theme

// Icon above a name, for the power menu and the capture menu
Rectangle {
    id: root

    property string iconName: ""
    property string text: ""
    property bool current: false
    property bool alarming: false

    signal clicked
    signal entered

    readonly property color ink: alarming ? Styling.inkOn(Styling.colors.danger) : Styling.colors.textPrimary

    width: 116
    height: 108
    radius: Styling.radii.card
    color: alarming ? Styling.colors.danger : current ? Styling.colors.surfaceRaised : Styling.colors.surfaceCard
    border.width: current ? 2 : 0
    border.color: alarming ? Styling.colors.textPrimary : Styling.colors.accent

    IconHandler {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 26
        iconName: root.iconName
        iconWidth: 28
        iconHeight: 28
        iconColor: root.ink
    }

    StyledText {
        x: 4
        width: parent.width - 8
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        y: 70
        text: root.text
        color: root.ink
        font.pixelSize: Styling.fonts.subtitle
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true

        // The first position is where the pointer rested when the menu opened.
        // Only moving it from there counts.
        property real restX: -1
        property real restY: -1

        onEntered: restX = -1
        onPositionChanged: event => {
            if (restX < 0) {
                restX = event.x
                restY = event.y
            } else if (Math.hypot(event.x - restX, event.y - restY) > 2) {
                root.entered()
            }
        }
        onClicked: root.clicked()
    }
}
