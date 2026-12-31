import QtQuick

import qs.modules.theme
import qs.modules.ui

// A titled card of related settings
Column {
    id: root

    property string title: ""
    default property alias content: body.data

    width: parent ? parent.width : 0
    spacing: Styling.spacing.section

    StyledText {
        visible: root.title !== ""
        text: root.title
        color: Styling.colors.textMuted
        font.bold: true
    }

    Rectangle {
        width: parent.width
        height: body.height + Styling.spacing.panelInner * 2
        radius: Styling.radii.card
        color: Styling.colors.panelBackground

        Column {
            id: body
            x: Styling.spacing.panelInner
            y: Styling.spacing.panelInner
            width: parent.width - Styling.spacing.panelInner * 2
            spacing: Styling.spacing.panelInner
        }
    }
}
