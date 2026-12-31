import QtQuick
import Quickshell
import Quickshell.Services.Polkit
import Quickshell.Wayland

import qs.modules.state
import qs.modules.theme
import qs.modules.ui

// Asks for the password when an app needs admin rights
Scope {
    id: root

    readonly property var flow: agent.flow
    property var screen: null

    PolkitAgent {
        id: agent
        onAuthenticationRequestStarted: {
            Panels.close()
            root.screen = Panels.focusedScreen()
        }
    }

    LazyLoader {
        active: agent.isActive && root.flow !== null

        component: PanelWindow {
            screen: root.screen
            color: Styling.colors.scrim
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "quickshell:password"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            Rectangle {
                anchors.centerIn: parent
                width: 420
                height: column.height + 40
                radius: Styling.radii.panel
                color: Styling.colors.panelBackground
                border.width: Styling.controls.borderWidth
                border.color: Styling.colors.borderSubtle

                Column {
                    id: column
                    x: 20
                    y: 20
                    width: parent.width - 40
                    spacing: Styling.spacing.panelInner

                    Row {
                        spacing: Styling.spacing.panel

                        IconHandler {
                            iconName: "shield"
                        }

                        StyledText {
                            text: "Admin rights needed"
                            font.pixelSize: Styling.fonts.bar
                            font.bold: true
                        }
                    }

                    StyledText {
                        width: parent.width
                        wrapMode: Text.WordWrap
                        text: root.flow ? root.flow.message : ""
                        color: Styling.colors.textSecondary
                        font.pixelSize: Styling.fonts.subtitle
                    }

                    // So a misleading message cannot hide what is really asked
                    StyledText {
                        width: parent.width
                        wrapMode: Text.WrapAnywhere
                        text: root.flow ? root.flow.actionId : ""
                        color: Styling.colors.textMuted
                        font.pixelSize: Styling.fonts.small
                    }

                    TextField {
                        id: field
                        width: parent.width
                        focus: true
                        enabled: !!root.flow && root.flow.isResponseRequired
                        placeholderText: root.flow ? root.flow.inputPrompt.replace(/:\s*$/, "") : ""
                        echoMode: root.flow && root.flow.responseVisible ? TextInput.Normal : TextInput.Password
                        error: !!root.flow && root.flow.failed
                        Component.onCompleted: forceActiveFocus()
                        onEnabledChanged: if (enabled) forceActiveFocus()
                        onAccepted: {
                            root.flow.submit(text)
                            text = ""
                        }
                        Keys.onEscapePressed: root.flow.cancelAuthenticationRequest()
                    }

                    StyledText {
                        width: parent.width
                        visible: text !== ""
                        wrapMode: Text.WordWrap
                        text: !root.flow ? "" : root.flow.supplementaryMessage || (root.flow.failed ? "That did not work. Try again." : "")
                        color: root.flow && (root.flow.supplementaryIsError || root.flow.failed) ? Styling.colors.danger : Styling.colors.textMuted
                    }

                    Row {
                        anchors.right: parent.right
                        spacing: Styling.spacing.workspace

                        Button {
                            text: "Cancel"
                            onClicked: root.flow.cancelAuthenticationRequest()
                        }

                        Button {
                            variant: "primary"
                            enabled: field.enabled
                            text: "Continue"
                            onClicked: field.accepted()
                        }
                    }
                }
            }
        }
    }
}
