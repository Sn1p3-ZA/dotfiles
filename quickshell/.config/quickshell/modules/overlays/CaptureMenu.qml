import QtQuick

import qs.modules.shell
import qs.modules.theme
import qs.modules.ui
import qs.services

// Screenshots, recordings and pickers
PanelSurface {
    name: "capture"
    middle: true
    panelWidth: 5 * 116 + 4 * Styling.spacing.workspace + padding * 2

    content: Column {
        spacing: Styling.spacing.barContent

        Grid {
            id: root

            property int index: 0
            readonly property var actions: [
                { key: "region", name: "Region", icon: "crop" },
                { key: "window", name: "Window", icon: "app-window" },
                { key: "screen", name: "Screen", icon: "monitor" },
                { key: "text", name: "Copy text", icon: "scan-text" },
                { key: "clipboard", name: "Clipboard", icon: "clipboard" },
                { key: "record-region", name: "Record region", icon: "scan" },
                { key: "record-screen", name: "Record screen", icon: "video" },
                { key: "colour", name: "Pick a colour", icon: "pipette" },
                { key: "emoji", name: "Emoji", icon: "smile" }
            ]

            columns: 5
            spacing: Styling.spacing.workspace
            focus: true

            function move(by) {
                index = (index + by + actions.length) % actions.length
            }

            Keys.onLeftPressed: move(-1)
            Keys.onRightPressed: move(1)
            Keys.onTabPressed: move(1)
            Keys.onBacktabPressed: move(-1)
            Keys.onUpPressed: move(-5)
            Keys.onDownPressed: move(5)
            Keys.onReturnPressed: Capture.run(actions[index].key)
            Keys.onEnterPressed: Capture.run(actions[index].key)

            Repeater {
                model: root.actions

                BigButton {
                    required property var modelData
                    required property int index

                    iconName: modelData.icon
                    text: modelData.name
                    current: root.index === index
                    onEntered: root.index = index
                    onClicked: Capture.run(modelData.key)
                }
            }
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Styling.spacing.workspace

            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: "Recordings hear"
                color: Styling.colors.textMuted
            }

            Repeater {
                model: [["sound", "The computer"], ["mic", "Your microphone"]]

                Row {
                    id: choice

                    required property var modelData

                    spacing: Styling.spacing.section

                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: choice.modelData[1]
                    }

                    Switch {
                        anchors.verticalCenter: parent.verticalCenter
                        focusPolicy: Qt.NoFocus // the arrow keys stay with the buttons
                        checked: Config.capture[choice.modelData[0]]
                        onToggled: Config.set("capture", choice.modelData[0], checked)
                    }
                }
            }
        }
    }
}
