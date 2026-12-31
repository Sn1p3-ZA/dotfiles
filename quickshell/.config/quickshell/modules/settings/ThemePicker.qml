import QtQuick

import qs.modules.theme
import qs.modules.ui

// A small picture of each theme
Flow {
    id: root

    spacing: Styling.spacing.panel

    Repeater {
        model: Palettes.all

        Rectangle {
            id: card

            required property var modelData
            readonly property bool selected: Palettes.current.key === modelData.key

            width: (root.width - root.spacing * 3) / 4
            height: 92
            radius: Styling.radii.small
            color: modelData.background
            border.width: selected || mouse.containsMouse || activeFocus ? 2 : 1
            border.color: selected ? Styling.colors.accent : mouse.containsMouse || activeFocus ? Styling.colors.textMuted : Styling.colors.borderSubtle
            activeFocusOnTab: true
            Keys.onReturnPressed: Palettes.choose(modelData.key)
            Keys.onSpacePressed: Palettes.choose(modelData.key)

            // The bar, then a panel with a line of text and the accent
            Rectangle {
                x: 8
                y: 8
                width: parent.width - 16
                height: 8
                radius: 3
                color: card.modelData.panel

                Rectangle {
                    x: 3
                    y: 2
                    width: 12
                    height: 4
                    radius: 2
                    color: card.modelData.accent
                }
            }

            Rectangle {
                x: 8
                y: 20
                width: parent.width - 16
                height: 40
                radius: 4
                color: card.modelData.panel

                Rectangle {
                    x: 6
                    y: 7
                    width: parent.width * 0.55
                    height: 4
                    radius: 2
                    color: card.modelData.text
                }

                Rectangle {
                    x: 6
                    y: 16
                    width: parent.width * 0.35
                    height: 4
                    radius: 2
                    color: card.modelData.textMuted
                }

                Row {
                    x: 6
                    y: 27
                    spacing: 4

                    Repeater {
                        model: [card.modelData.accent, card.modelData.danger, card.modelData.warning, card.modelData.success, card.modelData.info]

                        Rectangle {
                            required property string modelData
                            width: 7
                            height: 7
                            radius: 4
                            color: modelData
                        }
                    }
                }
            }

            StyledText {
                x: 8
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 8
                width: parent.width - 32
                text: card.modelData.name
                color: card.modelData.text
                elide: Text.ElideRight
            }

            IconHandler {
                visible: card.selected
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 8
                iconName: "check"
                iconWidth: 14
                iconHeight: 14
                iconColor: card.modelData.text
            }

            MouseArea {
                id: mouse
                anchors.fill: parent
                hoverEnabled: true
                onClicked: Palettes.choose(card.modelData.key)
            }
        }
    }
}
