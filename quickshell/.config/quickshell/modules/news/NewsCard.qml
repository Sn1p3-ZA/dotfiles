import QtQuick
import Quickshell
import Quickshell.Wayland

import qs.modules.state
import qs.modules.theme
import qs.modules.ui
import qs.services

// The newest headlines on the wallpaper of one monitor, below all windows
Variants {
    model: News.cardScreen ? [News.cardScreen] : []

    PanelWindow {
        id: window

        required property var modelData

        screen: modelData
        visible: News.items.length > 0
        color: "transparent"
        implicitWidth: 420
        implicitHeight: body.height + Styling.spacing.panelInner * 2
        exclusiveZone: 0
        WlrLayershell.namespace: "quickshell:news"
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        anchors {
            right: true
            bottom: true
        }

        margins {
            right: Styling.sizes.gap
            bottom: Styling.sizes.gap
        }

        Rectangle {
            anchors.fill: parent
            color: Styling.colors.panelBackground
            radius: Styling.radii.panel
            border.width: Styling.controls.borderWidth
            border.color: Styling.colors.borderSubtle
        }

        Column {
            id: body
            x: Styling.spacing.panelInner
            y: Styling.spacing.panelInner
            width: parent.width - x * 2

            Item {
                width: parent.width
                height: Styling.controls.height

                StyledText {
                    x: Styling.spacing.panel
                    anchors.verticalCenter: parent.verticalCenter
                    text: "News"
                    font.pixelSize: Styling.fonts.bar
                    font.bold: true
                }

                Button {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    size: "sm"
                    variant: "ghost"
                    text: "More"
                    onClicked: Panels.toggle("news", window.modelData)
                }
            }

            Repeater {
                model: News.mix(6)

                Headline {
                    required property var modelData
                    width: body.width
                    item: modelData
                }
            }
        }
    }
}
