import QtQuick
import Quickshell
import Quickshell.Wayland

import qs.modules.state
import qs.modules.theme
import qs.modules.ui
import qs.services

// The day in short, at the top of the main monitor. It never takes the keyboard, because
// it can appear while someone is typing.
LazyLoader {
    active: Morning.open && !Notifications.sharing

    component: PanelWindow {
        id: window

        screen: Monitors.mainScreen
        color: "transparent"
        exclusiveZone: 0
        implicitWidth: 520
        implicitHeight: body.height + Styling.spacing.barContent * 2
        WlrLayershell.namespace: "quickshell:morning"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        anchors.top: true
        margins.top: Styling.sizes.gap

        Rectangle {
            anchors.fill: parent
            color: Styling.colors.panelBackground
            radius: Styling.radii.panel
            border.width: Styling.controls.borderWidth
            border.color: Styling.colors.borderSubtle
        }

        component Heading: StyledText {
            color: Styling.colors.textMuted
            font.bold: true
        }

        Column {
            id: body
            x: Styling.spacing.barContent
            y: Styling.spacing.barContent
            width: parent.width - x * 2
            spacing: Styling.spacing.barContent

            Item {
                width: parent.width
                height: hello.height

                Column {
                    id: hello
                    spacing: 2

                    StyledText {
                        text: Morning.greeting
                        font.pixelSize: Styling.fonts.title
                        font.bold: true
                    }

                    StyledText {
                        text: Qt.formatDate(Time.now, "dddd d MMMM")
                        color: Styling.colors.textSecondary
                        font.pixelSize: Styling.fonts.subtitle
                    }
                }

                IconButton {
                    anchors.right: parent.right
                    iconName: "x"
                    iconWidth: 16
                    iconHeight: 16
                    onClicked: Morning.close()
                }
            }

            Button {
                visible: !Local.hasPlace
                text: "Set your town to see the weather"
                onClicked: Panels.openSettings("services")
            }

            Row {
                visible: Local.hasPlace
                spacing: Styling.spacing.panel

                IconHandler {
                    visible: !!Weather.now
                    anchors.verticalCenter: parent.verticalCenter
                    iconName: Weather.now ? Weather.iconFor(Weather.days[0].code, true) : "cloud"
                    iconWidth: 28
                    iconHeight: 28
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    StyledText {
                        text: Weather.now ? `${Weather.describe(Weather.days[0].code)}, ${Weather.days[0].low}° to ${Weather.days[0].high}°` : Weather.problem || "Getting the weather…"
                        font.pixelSize: Styling.fonts.subtitle
                    }

                    StyledText {
                        visible: !!Weather.now
                        text: Weather.now ? `${Weather.now.temperature}° now, ${Weather.days[0].rain}% chance of rain` : ""
                        color: Styling.colors.textMuted
                    }
                }
            }

            Column {
                visible: Config.calendar.countdowns && Countdowns.list.length > 0
                width: parent.width
                spacing: Styling.spacing.section

                Heading {
                    text: "Coming up"
                }

                Repeater {
                    model: Countdowns.list.slice(0, 3)

                    StyledText {
                        required property var modelData
                        width: parent.width
                        text: `${Countdowns.describe(modelData)}${modelData.days > 1 ? " to" : ":"} ${modelData.name}`
                        elide: Text.ElideRight
                        font.pixelSize: Styling.fonts.subtitle
                    }
                }
            }

            Column {
                width: parent.width
                spacing: Styling.spacing.section

                Heading {
                    text: "Reminders"
                }

                StyledText {
                    visible: Morning.reminders.length === 0
                    text: "Nothing for today"
                    color: Styling.colors.textSecondary
                    font.pixelSize: Styling.fonts.subtitle
                }

                Repeater {
                    model: Morning.reminders.slice(0, 5)

                    Item {
                        id: reminder

                        required property var modelData
                        readonly property bool late: modelData.due < Time.now.getTime()

                        width: parent.width
                        height: note.height

                        StyledText {
                            id: due
                            text: Notes.describe(reminder.modelData.due).replace(/^Today /, "")
                            color: reminder.late ? Styling.colors.warning : Styling.colors.textMuted
                            font.pixelSize: Styling.fonts.subtitle
                        }

                        StyledText {
                            id: note
                            anchors.left: due.right
                            anchors.leftMargin: Styling.spacing.panel
                            anchors.right: parent.right
                            text: reminder.modelData.text.split("\n")[0]
                            elide: Text.ElideRight
                            font.pixelSize: Styling.fonts.subtitle
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: Panels.open("notes")
                        }
                    }
                }

                StyledText {
                    visible: Morning.reminders.length > 5
                    text: `And ${Morning.reminders.length - 5} more`
                    color: Styling.colors.textMuted
                }
            }

            Column {
                visible: Markets.list.length > 0
                width: parent.width
                spacing: Styling.spacing.section

                Heading {
                    text: "Prices"
                }

                Grid {
                    id: prices
                    width: parent.width
                    columns: 2
                    columnSpacing: Styling.spacing.barContent * 2
                    rowSpacing: Styling.spacing.tight

                    Repeater {
                        model: Markets.list.slice(0, 6)

                        Item {
                            id: price

                            required property var modelData
                            readonly property int direction: Markets.direction(modelData.symbol)

                            width: (prices.width - prices.columnSpacing) / 2
                            height: name.height

                            StyledText {
                                id: name
                                anchors.left: parent.left
                                anchors.right: value.left
                                anchors.rightMargin: Styling.spacing.section
                                text: price.modelData.name
                                elide: Text.ElideRight
                                color: Styling.colors.textSecondary
                                font.pixelSize: Styling.fonts.subtitle
                            }

                            StyledText {
                                id: value
                                anchors.right: change.left
                                text: Markets.price(price.modelData.symbol)
                                font.pixelSize: Styling.fonts.subtitle
                            }

                            StyledText {
                                id: change
                                anchors.right: parent.right
                                width: 60
                                horizontalAlignment: Text.AlignRight
                                text: Markets.change(price.modelData.symbol)
                                color: price.direction > 0 ? Styling.colors.success : price.direction < 0 ? Styling.colors.danger : Styling.colors.textMuted
                                font.pixelSize: Styling.fonts.subtitle
                            }
                        }
                    }
                }
            }

            Column {
                visible: News.feeds.length > 0
                width: parent.width
                spacing: Styling.spacing.tight

                Heading {
                    text: Morning.chosen ? "Main news, picked by Claude" : "News"
                }

                StyledText {
                    visible: Morning.stories.length === 0
                    text: Morning.choosing ? "Picking the main stories…" : News.problem || "No news today"
                    color: Styling.colors.textSecondary
                    font.pixelSize: Styling.fonts.subtitle
                }

                Repeater {
                    model: Morning.stories

                    Rectangle {
                        id: story

                        required property var modelData

                        x: -Styling.spacing.section
                        width: body.width + Styling.spacing.section * 2
                        height: words.height + Styling.spacing.tight * 2
                        radius: Styling.radii.small
                        color: mouse.containsMouse ? Styling.colors.hoverHighlight : "transparent"

                        Column {
                            id: words
                            x: Styling.spacing.section
                            y: Styling.spacing.tight
                            width: parent.width - x * 2
                            spacing: 2

                            StyledText {
                                width: parent.width
                                text: story.modelData.text
                                wrapMode: Text.Wrap
                                maximumLineCount: 3
                                elide: Text.ElideRight
                                font.pixelSize: Styling.fonts.subtitle
                            }

                            StyledText {
                                text: News.about(story.modelData.item)
                                color: Styling.colors.textMuted
                            }
                        }

                        MouseArea {
                            id: mouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: News.open(story.modelData.item)
                        }
                    }
                }
            }
        }
    }
}
