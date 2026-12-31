import QtQuick

import qs.modules.state
import qs.modules.theme
import qs.modules.ui
import qs.services

// Also shown in Settings, where devices can be removed
Column {
    id: root

    readonly property bool inPanel: Panels.current === "system"

    spacing: Styling.spacing.workspace

    Component.onCompleted: Phones.search()

    PageHeader {
        title: "Phones and tablets"
        settingsPage: "phones"
    }

    StyledText {
        visible: !Phones.available
        width: parent.width
        wrapMode: Text.WordWrap
        text: "KDE Connect is not running"
        color: Styling.colors.textMuted
    }

    Repeater {
        model: Phones.paired

        Rectangle {
            id: card

            required property var modelData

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
                    height: Styling.controls.height

                    IconHandler {
                        id: icon
                        anchors.verticalCenter: parent.verticalCenter
                        iconName: Phones.iconOf(card.modelData)
                        iconColor: card.modelData.reachable ? Styling.colors.accent : Styling.colors.textMuted
                    }

                    Column {
                        anchors.left: icon.right
                        anchors.leftMargin: Styling.spacing.panel
                        anchors.right: forget.visible ? forget.left : parent.right
                        anchors.verticalCenter: parent.verticalCenter

                        StyledText {
                            width: parent.width
                            textFormat: Text.PlainText
                            text: card.modelData.name
                            font.pixelSize: Styling.fonts.subtitle
                            font.bold: true
                            elide: Text.ElideRight
                        }

                        StyledText {
                            text: Phones.statusOf(card.modelData)
                            color: Styling.colors.textMuted
                            font.pixelSize: Styling.fonts.small
                        }
                    }

                    IconButton {
                        id: forget
                        visible: !root.inPanel
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        iconName: "trash"
                        iconWidth: 16
                        iconHeight: 16
                        iconColor: Styling.colors.textMuted
                        toolTipText: "Unpair"
                        onClicked: Phones.run("unpair", card.modelData)
                    }
                }

                Grid {
                    id: actions

                    visible: card.modelData.reachable
                    columns: 2
                    spacing: Styling.spacing.workspace

                    Repeater {
                        model: [
                            { key: "ring", needs: "findmyphone", name: "Ring", icon: "bell-ring" },
                            { key: "clipboard", needs: "clipboard", name: "Send clipboard", icon: "clipboard" },
                            { key: "files", needs: "share", name: "Send files", icon: "upload" },
                            { key: "browse", needs: "sftp", name: "Browse files", icon: "folder" }
                        ].filter(a => card.modelData.can.includes(a.needs))

                        Rectangle {
                            id: action

                            required property var modelData
                            readonly property bool working: Phones.busy === modelData.key + " " + card.modelData.id

                            width: (body.width - actions.spacing) / 2
                            height: Styling.controls.height
                            radius: Styling.radii.small
                            color: mouse.containsMouse && Phones.busy === "" ? Styling.colors.buttonSurface : Styling.colors.surfaceRaised

                            IconHandler {
                                id: picture
                                x: Styling.spacing.panel
                                anchors.verticalCenter: parent.verticalCenter
                                iconName: action.modelData.icon
                                iconWidth: 16
                                iconHeight: 16
                            }

                            StyledText {
                                anchors.left: picture.right
                                anchors.leftMargin: Styling.spacing.workspace
                                anchors.verticalCenter: parent.verticalCenter
                                text: action.working ? "Working…" : action.modelData.name
                            }

                            MouseArea {
                                id: mouse
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: {
                                    Phones.run(action.modelData.key, card.modelData)
                                    // The file window would open behind the panel
                                    if (action.modelData.key === "files") {
                                        Panels.close()
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    StyledText {
        visible: Phones.problem !== ""
        width: parent.width
        wrapMode: Text.WordWrap
        textFormat: Text.PlainText
        text: Phones.problem
        color: Styling.colors.warning
    }

    StyledText {
        visible: Phones.nearby.length > 0
        text: "Nearby"
        color: Styling.colors.textMuted
    }

    Repeater {
        model: Phones.nearby

        SettingsRow {
            id: found

            required property var modelData

            width: root.width
            label: modelData.name
            description: modelData.code !== "" ? `Check that it shows the code ${modelData.code}` : ""

            Button {
                visible: !found.modelData.asking
                size: "sm"
                variant: found.modelData.asked ? "primary" : "secondary"
                text: found.modelData.asked ? "Accept" : "Pair"
                onClicked: Phones.run(found.modelData.asked ? "accept" : "pair", found.modelData)
            }

            Button {
                visible: found.modelData.asked || found.modelData.asking
                size: "sm"
                variant: "ghost"
                text: found.modelData.asked ? "Reject" : "Cancel"
                onClicked: Phones.run("reject", found.modelData)
            }
        }
    }

    StyledText {
        visible: Phones.available && Phones.connected.length === 0
        width: parent.width
        wrapMode: Text.WordWrap
        text: "To connect, open KDE Connect on the phone. It has to be on the same network as this computer."
        color: Styling.colors.textMuted
    }
}
