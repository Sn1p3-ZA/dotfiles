import QtQuick

import qs.modules.state
import qs.modules.theme
import qs.modules.ui
import qs.services

// Also shown in Settings, where accounts can be added and removed
Column {
    id: root

    readonly property bool inPanel: Panels.current === "system"
    property string removing: "" // the account whose bin has been pressed once

    spacing: Styling.spacing.workspace

    Component.onCompleted: {
        Cloud.problem = ""
        Cloud.refresh()
        Cloud.askSpace()
    }

    PageHeader {
        title: "Cloud storage"
        settingsPage: "cloud"
    }

    StyledText {
        visible: !Cloud.available || Cloud.all.length === 0
        width: parent.width
        wrapMode: Text.WordWrap
        text: !Cloud.available ? "rclone is not installed" : root.inPanel ? "No accounts yet. Add one in Settings." : "No accounts yet"
        color: Styling.colors.textMuted
    }

    Repeater {
        model: Cloud.all

        Rectangle {
            id: card

            required property var modelData
            readonly property bool on: modelData.state === "on"
            readonly property bool working: Cloud.busy.endsWith(" " + modelData.name)

            width: root.width
            height: body.height + Styling.spacing.panelInner * 2
            radius: Styling.radii.card
            color: Styling.colors.surfaceCard

            Column {
                id: body
                x: Styling.spacing.panelInner
                y: Styling.spacing.panelInner
                width: parent.width - x * 2
                spacing: Styling.spacing.panelInner

                Item {
                    width: parent.width
                    height: Math.max(Styling.controls.height, words.height)

                    IconHandler {
                        id: icon
                        anchors.verticalCenter: parent.verticalCenter
                        iconName: "cloud"
                        iconColor: card.on ? Styling.colors.accent : card.modelData.state === "problem" ? Styling.colors.warning : Styling.colors.textMuted
                    }

                    Column {
                        id: words
                        anchors.left: icon.right
                        anchors.leftMargin: Styling.spacing.panel
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter

                        StyledText {
                            width: parent.width
                            textFormat: Text.PlainText
                            text: card.modelData.name + "  ·  " + (Cloud.typeNames[card.modelData.type] || card.modelData.type)
                            font.pixelSize: Styling.fonts.subtitle
                            font.bold: true
                            elide: Text.ElideRight
                        }

                        StyledText {
                            width: parent.width
                            wrapMode: Text.WordWrap
                            textFormat: Text.PlainText
                            text: card.working ? "Working…" : Cloud.statusOf(card.modelData)
                            color: Styling.colors.textMuted
                            font.pixelSize: Styling.fonts.small
                        }
                    }
                }

                Row {
                    spacing: Styling.spacing.section

                    Button {
                        visible: card.on
                        size: "sm"
                        text: "Open"
                        onClicked: {
                            Cloud.open(card.modelData)
                            Panels.close()
                        }
                    }

                    Button {
                        size: "sm"
                        enabled: Cloud.busy === ""
                        // A problem keeps trying until it is disconnected
                        text: card.modelData.state === "off" ? "Connect" : "Disconnect"
                        onClicked: Cloud.run(card.modelData.state === "off" ? "connect" : "disconnect", card.modelData)
                    }

                    Button {
                        visible: card.modelData.browser && !root.inPanel
                        size: "sm"
                        variant: "ghost"
                        enabled: Cloud.busy === ""
                        text: "Sign in again"
                        onClicked: Cloud.run("signin", card.modelData)
                    }

                    Button {
                        visible: !root.inPanel
                        size: "sm"
                        variant: root.removing === card.modelData.name ? "danger" : "ghost"
                        enabled: Cloud.busy === ""
                        text: root.removing === card.modelData.name ? "Remove? Files stay in the cloud" : "Remove"
                        onClicked: {
                            if (root.removing === card.modelData.name) {
                                root.removing = ""
                                Cloud.run("remove", card.modelData)
                            } else {
                                root.removing = card.modelData.name
                            }
                        }
                    }
                }
            }
        }
    }

    // Folders of all accounts and this computer together. Settings has its own card for them
    Repeater {
        model: root.inPanel ? Cloud.library : []

        SettingsRow {
            id: together

            required property var modelData

            label: modelData.kind + " everywhere"
            description: Cloud.libraryStatus(modelData)

            Button {
                size: "sm"
                enabled: together.modelData.on
                text: "Open"
                onClicked: {
                    Apps.openFolder(together.modelData.path)
                    Panels.close()
                }
            }
        }
    }

    StyledText {
        visible: Cloud.problem !== ""
        width: parent.width
        wrapMode: Text.WordWrap
        textFormat: Text.PlainText
        text: Cloud.problem
        color: Styling.colors.warning
    }
}
