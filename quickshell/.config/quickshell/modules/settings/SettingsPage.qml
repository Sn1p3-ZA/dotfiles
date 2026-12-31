import QtQuick

import qs.modules.theme
import qs.modules.ui

// Title, reset button and a scrolling column of settings
Item {
    id: root

    property string title: ""
    property string description: ""
    property bool canReset: false
    default property alias content: body.data

    signal reset

    Flickable {
        id: flick
        anchors.fill: parent
        contentHeight: column.height + Styling.spacing.barContent * 2
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        Column {
            id: column
            x: 24
            y: Styling.spacing.barContent
            width: flick.width - 48
            spacing: 20

            Item {
                width: parent.width
                height: heading.height

                Column {
                    id: heading
                    width: parent.width - 80
                    spacing: 2

                    Label {
                        variant: "title"
                        text: root.title
                    }

                    Label {
                        visible: text !== ""
                        variant: "muted"
                        text: root.description
                        width: parent.width
                        wrapMode: Text.WordWrap
                    }
                }

                Button {
                    visible: root.canReset
                    anchors.right: parent.right
                    size: "sm"
                    variant: "ghost"
                    text: "Reset"
                    onClicked: root.reset()
                }
            }

            Column {
                id: body
                width: parent.width
                spacing: Styling.spacing.barContent
            }
        }
    }

    // How far down the page is
    Rectangle {
        visible: flick.contentHeight > flick.height
        anchors.right: parent.right
        anchors.rightMargin: 4
        y: flick.visibleArea.yPosition * flick.height
        width: 4
        height: flick.visibleArea.heightRatio * flick.height
        radius: 2
        color: Styling.colors.buttonSurface
    }
}
