import QtQuick
import Quickshell

import qs.modules.state
import qs.modules.theme
import qs.modules.ui

// A normal window: pages on the left, the chosen page on the right.
// rules.lua makes it float.
LazyLoader {
    id: loader

    active: Panels.settingsOpen

    component: FloatingWindow {
        id: window

        title: "Settings"
        color: Styling.colors.shellBg
        implicitWidth: 900
        implicitHeight: 640
        minimumSize: Qt.size(720, 480)

        onClosed: Panels.settingsOpen = false

        Item {
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: Panels.settingsOpen = false

            Rectangle {
                id: side
                width: 220
                height: parent.height
                color: Styling.colors.panelBackground

                TextField {
                    id: search
                    x: Styling.spacing.panel
                    y: Styling.spacing.barContent
                    width: parent.width - Styling.spacing.panel * 2
                    placeholderText: "Search settings"
                    onAccepted: {
                        if (list.found.length > 0) {
                            Panels.settingsPage = list.found[0].key
                        }
                    }
                }

                Flickable {
                    anchors.top: search.bottom
                    anchors.topMargin: Styling.spacing.panel
                    anchors.bottom: parent.bottom
                    x: Styling.spacing.section
                    width: parent.width - Styling.spacing.section * 2
                    contentHeight: list.height
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    Column {
                        id: list

                        readonly property var found: {
                            const wanted = search.text.trim().toLowerCase()
                            return Panels.settingsPages.filter(p => `${p.name} ${p.words}`.toLowerCase().includes(wanted))
                        }

                        width: parent.width
                        spacing: 2

                        Repeater {
                            model: list.found

                            Rectangle {
                                id: entry

                                required property var modelData
                                readonly property bool current: Panels.settingsPage === modelData.key

                                width: list.width
                                height: Styling.controls.height
                                radius: Styling.radii.small
                                color: current ? Styling.colors.accent : mouse.containsMouse || activeFocus ? Styling.colors.hoverHighlight : "transparent"
                                activeFocusOnTab: true
                                Keys.onReturnPressed: Panels.settingsPage = modelData.key
                                Keys.onSpacePressed: Panels.settingsPage = modelData.key

                                IconHandler {
                                    x: Styling.spacing.panel
                                    anchors.verticalCenter: parent.verticalCenter
                                    iconName: entry.modelData.icon
                                    iconWidth: 16
                                    iconHeight: 16
                                    iconColor: entry.current ? Styling.colors.accentInk : Styling.colors.textSecondary
                                }

                                StyledText {
                                    x: 36
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: entry.modelData.name
                                    color: entry.current ? Styling.colors.accentInk : Styling.colors.textPrimary
                                    font.pixelSize: Styling.fonts.subtitle
                                }

                                MouseArea {
                                    id: mouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: Panels.settingsPage = entry.modelData.key
                                }
                            }
                        }

                        StyledText {
                            visible: list.found.length === 0
                            leftPadding: Styling.spacing.panel
                            text: "Nothing found"
                            color: Styling.colors.textMuted
                        }
                    }
                }
            }

            Loader {
                anchors.left: side.right
                anchors.right: parent.right
                height: parent.height
                source: ({
                    appearance: "AppearancePage.qml",
                    wallpaper: "WallpaperPage.qml",
                    bar: "BarPage.qml",
                    displays: "DisplaysPage.qml",
                    workspaces: "WorkspacesPage.qml",
                    sound: "SoundSettings.qml",
                    network: "NetworkSettings.qml",
                    bluetooth: "BluetoothSettings.qml",
                    phones: "PhoneSettings.qml",
                    cloud: "CloudSettings.qml",
                    notifications: "NotificationSettings.qml",
                    focus: "FocusSettings.qml",
                    power: "PowerPage.qml",
                    input: "InputPage.qml",
                    tablet: "TabletPage.qml",
                    shortcuts: "ShortcutsPage.qml",
                    apps: "AppsPage.qml",
                    webapps: "WebAppsPage.qml",
                    services: "ServicesPage.qml",
                    news: "NewsPage.qml",
                    about: "AboutPage.qml"
                })[Panels.settingsPage] || "AppearancePage.qml"
            }
        }
    }
}
