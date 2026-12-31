import QtQuick

import qs.modules.state
import qs.modules.theme
import qs.modules.ui
import qs.services

Rectangle {
    id: root

    height: body.height + Styling.spacing.panelInner * 2
    radius: Styling.radii.card
    color: Styling.colors.surfaceCard

    Column {
        id: body
        x: Styling.spacing.panelInner
        y: Styling.spacing.panelInner
        width: parent.width - Styling.spacing.panelInner * 2
        spacing: Styling.spacing.panelInner

        Button {
            visible: !Local.hasPlace
            width: parent.width
            text: "Set your town to see the weather"
            onClicked: Panels.openSettings("services")
        }

        StyledText {
            visible: Local.hasPlace && !Weather.now
            text: Weather.problem || "Getting the weather…"
            color: Styling.colors.textMuted
        }

        Item {
            visible: !!Weather.now
            width: parent.width
            height: 40

            IconHandler {
                id: sky
                anchors.verticalCenter: parent.verticalCenter
                iconName: Weather.now ? Weather.iconFor(Weather.now.code, Weather.now.day) : "cloud"
                iconWidth: 32
                iconHeight: 32
            }

            StyledText {
                id: degrees
                anchors.left: sky.right
                anchors.leftMargin: Styling.spacing.panel
                anchors.verticalCenter: parent.verticalCenter
                text: Weather.now ? Weather.now.temperature + Weather.unit : ""
                font.pixelSize: Styling.fonts.title
                font.bold: true
            }

            Column {
                anchors.right: parent.right
                anchors.left: degrees.right
                anchors.leftMargin: Styling.spacing.panel
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                StyledText {
                    width: parent.width
                    horizontalAlignment: Text.AlignRight
                    elide: Text.ElideRight
                    text: Weather.now ? `${Weather.describe(Weather.now.code)} in ${Local.place.name}` : ""
                    color: Styling.colors.textSecondary
                }

                StyledText {
                    width: parent.width
                    horizontalAlignment: Text.AlignRight
                    text: Weather.now ? `Feels like ${Weather.now.feels}°, wind ${Weather.now.wind}` : ""
                    color: Styling.colors.textMuted
                    font.pixelSize: Styling.fonts.small
                }
            }
        }

        Row {
            visible: Weather.days.length > 0
            width: parent.width
            spacing: 0

            Repeater {
                model: Weather.days

                Column {
                    id: day

                    required property var modelData

                    width: body.width / Weather.days.length
                    spacing: Styling.spacing.tight

                    StyledText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: day.modelData.date.toDateString() === Time.now.toDateString() ? "Today" : Qt.formatDate(day.modelData.date, "ddd")
                        color: Styling.colors.textMuted
                        font.pixelSize: Styling.fonts.small
                    }

                    IconHandler {
                        anchors.horizontalCenter: parent.horizontalCenter
                        iconName: Weather.iconFor(day.modelData.code, true)
                    }

                    StyledText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: `${day.modelData.high}° / ${day.modelData.low}°`
                        font.pixelSize: Styling.fonts.small
                    }
                }
            }
        }
    }
}
