import QtQuick

import qs.modules.shell
import qs.modules.state
import qs.modules.theme
import qs.modules.ui
import qs.services

// Arrow keys and Enter, or the mouse. Everything but Lock asks once more.
PanelSurface {
    name: "power"
    middle: true
    panelWidth: 5 * 116 + 4 * Styling.spacing.workspace + padding * 2

    content: Column {
        id: root

        property int index: Math.max(0, Session.actions.findIndex(a => a.key === Panels.page))
        property int asking: -1 // the button that has been pressed once

        spacing: Styling.spacing.panelInner
        Component.onCompleted: Session.check()
        focus: true

        function press(i) {
            index = i
            const action = Session.actions[i]
            if (action.confirm && asking !== i) {
                asking = i
                return
            }
            Panels.close()
            Session.run(action.key)
        }

        function move(by) {
            asking = -1
            index = (index + by + Session.actions.length) % Session.actions.length
        }

        Keys.onLeftPressed: move(-1)
        Keys.onRightPressed: move(1)
        Keys.onTabPressed: move(1)
        Keys.onBacktabPressed: move(-1)
        Keys.onReturnPressed: press(index)
        Keys.onEnterPressed: press(index)

        Row {
            spacing: Styling.spacing.workspace

            Repeater {
                model: Session.actions

                BigButton {
                    required property var modelData
                    required property int index

                    iconName: modelData.icon
                    text: modelData.name
                    current: root.index === index
                    alarming: root.asking === index
                    onEntered: {
                        if (root.index !== index) {
                            root.asking = -1
                            root.index = index
                        }
                    }
                    onClicked: root.press(index)
                }
            }
        }

        StyledText {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: root.asking >= 0 ? `Press again to ${Session.actions[root.asking].name.toLowerCase()}` : "Arrow keys to choose, Enter to confirm, Escape to cancel"
            color: root.asking >= 0 ? Styling.colors.textPrimary : Styling.colors.textMuted
        }

        Column {
            visible: Session.unfinished.length > 0
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Styling.spacing.tight

            Repeater {
                model: Session.unfinished

                Row {
                    id: warning

                    required property string modelData

                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: Styling.spacing.section

                    IconHandler {
                        anchors.verticalCenter: parent.verticalCenter
                        iconName: "info"
                        iconWidth: 16
                        iconHeight: 16
                        iconColor: Styling.colors.warning
                    }

                    StyledText {
                        textFormat: Text.PlainText
                        text: warning.modelData
                        color: Styling.colors.warning
                    }
                }
            }
        }
    }
}
