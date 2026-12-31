import QtQuick

import qs.modules.theme
import qs.modules.ui
import qs.services

// One headline. A click opens it in the browser.
Rectangle {
    id: root

    required property var item
    property bool current: false

    signal opened

    implicitHeight: words.height + Styling.spacing.section * 2
    radius: Styling.radii.small
    color: current || mouse.containsMouse ? Styling.colors.hoverHighlight : "transparent"

    Column {
        id: words
        x: Styling.spacing.panel
        y: Styling.spacing.section
        width: parent.width - x * 2
        spacing: 2

        StyledText {
            width: parent.width
            text: root.item.title
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
            color: News.opened[root.item.link] ? Styling.colors.textMuted : Styling.colors.textPrimary
            font.pixelSize: Styling.fonts.subtitle
        }

        StyledText {
            width: parent.width
            text: News.about(root.item)
            elide: Text.ElideRight
            color: Styling.colors.textMuted
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        onClicked: {
            News.open(root.item)
            root.opened()
        }
    }
}
