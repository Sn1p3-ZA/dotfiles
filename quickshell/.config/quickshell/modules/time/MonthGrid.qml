import QtQuick

import qs.modules.state
import qs.modules.theme
import qs.modules.ui

Column {
    id: root

    property date month: new Date(Time.now.getFullYear(), Time.now.getMonth(), 1)
    readonly property int firstDay: Qt.locale().firstDayOfWeek
    readonly property date firstCell: new Date(month.getFullYear(), month.getMonth(), 1 - (month.getDay() - firstDay + 7) % 7)

    spacing: Styling.spacing.section

    function turn(by) {
        month = new Date(month.getFullYear(), month.getMonth() + by, 1)
    }

    Item {
        width: parent.width
        height: Styling.controls.height

        StyledText {
            x: Styling.spacing.section
            anchors.verticalCenter: parent.verticalCenter
            text: Qt.formatDate(root.month, "MMMM yyyy")
            font.pixelSize: Styling.fonts.bar
            font.bold: true
        }

        Row {
            anchors.right: parent.right

            Button {
                visible: Qt.formatDate(root.month, "yyyyMM") !== Qt.formatDate(Time.now, "yyyyMM")
                size: "sm"
                variant: "ghost"
                text: "Today"
                onClicked: root.month = new Date(Time.now.getFullYear(), Time.now.getMonth(), 1)
            }

            IconButton {
                iconName: "chevron-left"
                onClicked: root.turn(-1)
            }

            IconButton {
                iconName: "chevron-right"
                onClicked: root.turn(1)
            }
        }
    }

    Grid {
        columns: 7

        Repeater {
            model: 7

            StyledText {
                required property int index
                width: root.width / 7
                horizontalAlignment: Text.AlignHCenter
                text: Qt.locale().dayName((root.firstDay + index) % 7, Locale.ShortFormat)
                color: Styling.colors.textMuted
                font.pixelSize: Styling.fonts.small
            }
        }

        Repeater {
            model: 42

            Item {
                id: cell

                required property int index
                readonly property date day: new Date(root.firstCell.getFullYear(), root.firstCell.getMonth(), root.firstCell.getDate() + index)
                readonly property bool today: day.toDateString() === Time.now.toDateString()

                width: root.width / 7
                height: 32

                Rectangle {
                    anchors.centerIn: parent
                    width: 28
                    height: 28
                    radius: Styling.radii.small
                    color: cell.today ? Styling.colors.accent : "transparent"
                }

                StyledText {
                    anchors.centerIn: parent
                    text: cell.day.getDate()
                    font.pixelSize: Styling.fonts.subtitle
                    font.bold: cell.today
                    color: cell.today ? Styling.colors.accentInk : cell.day.getMonth() === root.month.getMonth() ? Styling.colors.textPrimary : Styling.colors.textInactive
                }
            }
        }
    }
}
