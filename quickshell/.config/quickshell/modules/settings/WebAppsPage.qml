import QtQuick

import qs.modules.theme
import qs.modules.ui
import qs.services

SettingsPage {
    id: root

    title: "Web apps"
    description: "Websites that open in their own window, like any other app"

    function add() {
        if (address.text.trim() !== "" && !WebApps.busy) {
            WebApps.add(name.text.trim(), address.text.trim())
        }
    }

    Component.onCompleted: {
        WebApps.problem = ""
        WebApps.refresh()
        address.forceActiveFocus()
    }

    Connections {
        target: WebApps
        function onAdded() {
            address.clear()
            name.clear()
            address.forceActiveFocus()
        }
    }

    Group {
        title: "Add a web app"

        SettingsRow {
            label: "Address"

            TextField {
                id: address
                width: 300
                placeholderText: "youtube.com"
                onTextEdited: WebApps.problem = ""
                onAccepted: root.add()
            }
        }

        SettingsRow {
            label: "Name"
            description: "Leave empty to use the site's own name"

            TextField {
                id: name
                width: 300
                onTextEdited: WebApps.problem = ""
                onAccepted: root.add()
            }
        }

        Item {
            width: parent.width
            height: Math.max(addButton.height, message.height)

            StyledText {
                id: message
                anchors.left: parent.left
                anchors.right: addButton.left
                anchors.rightMargin: Styling.spacing.panel
                anchors.verticalCenter: parent.verticalCenter
                wrapMode: Text.WordWrap
                text: WebApps.problem
                color: Styling.colors.danger
            }

            Button {
                id: addButton
                anchors.right: parent.right
                variant: "primary"
                enabled: address.text.trim() !== "" && !WebApps.busy
                text: WebApps.busy ? "Working…" : "Add"
                onClicked: root.add()
            }
        }
    }

    Group {
        title: "Your web apps"

        StyledText {
            visible: WebApps.all.length === 0
            text: "None yet"
            color: Styling.colors.textMuted
        }

        Repeater {
            model: WebApps.all

            Item {
                id: app

                required property var modelData

                width: parent.width
                height: row.height

                Image {
                    id: icon
                    visible: app.modelData.icon !== ""
                    anchors.verticalCenter: parent.verticalCenter
                    width: 28
                    height: 28
                    sourceSize: Qt.size(56, 56)
                    cache: false
                    source: app.modelData.icon !== "" ? "file://" + app.modelData.icon : ""
                }

                IconHandler {
                    visible: !icon.visible
                    x: 4
                    anchors.verticalCenter: parent.verticalCenter
                    iconName: "globe"
                    iconColor: Styling.colors.textSecondary
                }

                SettingsRow {
                    id: row
                    x: 40
                    width: parent.width - x
                    label: app.modelData.name
                    description: app.modelData.url

                    Button {
                        text: "Open"
                        onClicked: WebApps.open(app.modelData)
                    }

                    IconButton {
                        iconName: "trash"
                        iconWidth: 16
                        iconHeight: 16
                        enabled: !WebApps.busy
                        toolTipText: "Remove"
                        onClicked: WebApps.remove(app.modelData)
                    }
                }
            }
        }
    }
}
