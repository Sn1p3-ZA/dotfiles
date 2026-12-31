import QtQuick
import Quickshell
import Quickshell.Widgets

import qs.modules.state
import qs.modules.theme
import qs.modules.ui
import qs.services

// The left menu: pinned apps, folders, Settings and power
PanelSurface {
    name: "home"
    side: "left"
    panelWidth: 340

    content: Column {
        id: root

        spacing: Styling.spacing.panelInner

        // Looks like a search field, but Wofi does the searching
        Rectangle {
            width: parent.width
            height: Styling.controls.height
            radius: Styling.radii.small
            color: search.containsMouse ? Styling.colors.surfaceRaised : Styling.colors.surfaceCard
            border.width: Styling.controls.borderWidth
            border.color: Styling.colors.borderSubtle

            IconHandler {
                x: Styling.spacing.panel
                anchors.verticalCenter: parent.verticalCenter
                iconName: "search"
                iconWidth: 16
                iconHeight: 16
                iconColor: Styling.colors.textMuted
            }

            StyledText {
                x: 34
                anchors.verticalCenter: parent.verticalCenter
                text: "Search apps…"
                color: Styling.colors.textMuted
                font.pixelSize: Styling.fonts.subtitle
            }

            StyledText {
                anchors.right: parent.right
                anchors.rightMargin: Styling.spacing.panel
                anchors.verticalCenter: parent.verticalCenter
                text: "Super+R"
                color: Styling.colors.textMuted
                font.pixelSize: Styling.fonts.small
            }

            MouseArea {
                id: search
                anchors.fill: parent
                hoverEnabled: true
                onClicked: {
                    Panels.close()
                    Apps.openLauncher()
                }
            }
        }

        Grid {
            visible: Apps.pinned.length > 0
            columns: 4

            Repeater {
                model: Apps.pinned

                Rectangle {
                    id: app

                    required property var modelData

                    width: root.width / 4
                    height: 78
                    radius: Styling.radii.card
                    activeFocusOnTab: true
                    color: mouse.containsMouse || activeFocus ? Styling.colors.hoverHighlight : "transparent"

                    function start() {
                        Panels.close()
                        modelData.execute()
                    }

                    Keys.onReturnPressed: start()
                    Keys.onSpacePressed: start()

                    IconImage {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: Styling.spacing.workspace
                        implicitSize: 36
                        source: AppIcons.forClass(app.modelData.id)
                    }

                    StyledText {
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: Styling.spacing.section
                        x: Styling.spacing.tight
                        width: parent.width - Styling.spacing.tight * 2
                        horizontalAlignment: Text.AlignHCenter
                        text: app.modelData.name
                        color: Styling.colors.textSecondary
                        font.pixelSize: Styling.fonts.small
                        elide: Text.ElideRight
                    }

                    MouseArea {
                        id: mouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: event => event.button === Qt.RightButton ? Apps.togglePin(app.modelData.id) : app.start()
                    }
                }
            }
        }

        Column {
            width: parent.width

            StyledText {
                leftPadding: Styling.spacing.panel
                bottomPadding: Styling.spacing.tight
                text: "Places"
                color: Styling.colors.textMuted
            }

            Repeater {
                model: Array.from(Config.menu.places)

                MenuItem {
                    required property string modelData
                    text: modelData === "~" ? "Home" : modelData.replace(/\/+$/, "").split("/").pop()
                    iconName: ({ Home: "house", Projects: "code", Downloads: "download", Pictures: "image", Videos: "video", Music: "music" })[text] || "folder"
                    onClicked: {
                        Panels.close()
                        Apps.openFolder(modelData)
                    }
                }
            }
        }

        MenuItem {
            iconName: "sticky-note"
            text: "Notes"
            detail: "Super+K"
            onClicked: Panels.open("notes", Panels.screen)
        }

        Separator {}

        Item {
            width: parent.width
            height: Styling.controls.height

            IconHandler {
                id: face
                x: Styling.spacing.panel
                anchors.verticalCenter: parent.verticalCenter
                iconName: "user"
                iconWidth: 16
                iconHeight: 16
                iconColor: Styling.colors.textSecondary
            }

            StyledText {
                anchors.left: face.right
                anchors.leftMargin: Styling.spacing.section
                anchors.right: buttons.left
                anchors.verticalCenter: parent.verticalCenter
                text: {
                    const user = Quickshell.env("USER") || ""
                    return user.charAt(0).toUpperCase() + user.slice(1)
                }
                font.pixelSize: Styling.fonts.subtitle
                elide: Text.ElideRight
            }

            Row {
                id: buttons
                anchors.right: parent.right
                spacing: Styling.spacing.tight

                IconButton {
                    iconName: "settings"
                    toolTipText: "Settings"
                    onClicked: Panels.openSettings()
                }

                IconButton {
                    iconName: "power"
                    toolTipText: "Power"
                    onClicked: Panels.open("power", Panels.screen)
                }
            }
        }
    }
}
