import QtQuick

import qs.modules.shell
import qs.modules.theme
import qs.modules.ui
import qs.services

// Every shortcut, read from the keybinds Hyprland is using
PanelSurface {
    name: "keys"
    middle: true
    panelWidth: 940
    padding: 20

    content: Row {
        id: root

        // Fills three columns, always adding to the shortest
        readonly property var columns: {
            const all = [{ size: 0, groups: [] }, { size: 0, groups: [] }, { size: 0, groups: [] }]
            for (const group of Shortcuts.groups) {
                const shortest = all.reduce((a, b) => b.size < a.size ? b : a)
                shortest.groups.push(group)
                shortest.size += group.items.length + 2
            }
            return all.map(c => c.groups)
        }

        spacing: 28
        Component.onCompleted: Shortcuts.refresh()

        Repeater {
            model: root.columns

            Column {
                id: column

                required property var modelData

                width: (root.width - root.spacing * 2) / 3
                spacing: 18

                Repeater {
                    model: column.modelData

                    Column {
                        id: group

                        required property var modelData

                        width: column.width
                        spacing: Styling.spacing.section

                        StyledText {
                            text: group.modelData.name
                            font.pixelSize: Styling.fonts.bar
                            font.bold: true
                        }

                        Repeater {
                            model: group.modelData.items

                            Item {
                                id: line

                                required property var modelData

                                width: group.width
                                height: Math.max(what.height, keys.height)

                                StyledText {
                                    id: what
                                    anchors.left: parent.left
                                    anchors.right: keys.left
                                    anchors.rightMargin: Styling.spacing.workspace
                                    text: line.modelData.text
                                    color: Styling.colors.textSecondary
                                    wrapMode: Text.WordWrap
                                }

                                Rectangle {
                                    id: keys
                                    anchors.right: parent.right
                                    width: keyText.width + 12
                                    height: keyText.height + 4
                                    radius: Styling.radii.block
                                    color: Styling.colors.surfaceRaised

                                    StyledText {
                                        id: keyText
                                        anchors.centerIn: parent
                                        text: line.modelData.keys
                                        font.pixelSize: Styling.fonts.small
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
