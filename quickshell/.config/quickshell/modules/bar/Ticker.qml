import QtQuick

import qs.modules.state
import qs.modules.theme
import qs.modules.ui
import qs.services

// Prices in the bar. They stand still when all of them fit. Otherwise they turn over a
// line at a time; scrolling does that too.
Item {
    id: root

    property real maxWidth: 600
    property int line: 0
    readonly property int lineHeight: Styling.controls.iconButtonSize
    readonly property int lines: Math.max(1, Math.round(flow.implicitHeight / lineHeight))

    implicitWidth: flow.childrenRect.width
    implicitHeight: lineHeight
    clip: true

    onLinesChanged: line = 0

    function turn(by) {
        line = (line + by + lines) % lines
    }

    Timer {
        interval: 10000
        repeat: true
        running: root.lines > 1 && !hover.hovered
        onTriggered: root.turn(1)
    }

    HoverHandler {
        id: hover
    }

    Flow {
        id: flow
        width: root.maxWidth
        y: -root.line * root.lineHeight

        Behavior on y {
            enabled: Styling.animation.enabled
            NumberAnimation {
                duration: Styling.duration(300)
                easing.type: Easing.OutCubic
            }
        }

        Repeater {
            model: Markets.list

            BarItem {
                id: item

                required property var modelData
                readonly property int direction: Markets.direction(modelData.symbol)

                padding: 10
                opacity: Markets.old ? 0.5 : 1
                tooltip: Markets.fetched.getTime() === 0 ? Markets.problem
                    : `Since the last close. Fetched at ${Qt.formatDateTime(Markets.fetched, Config.bar.clock24 ? "HH:mm" : "h:mm AP")}`
                onClicked: Markets.open(modelData.symbol)
                onRightClicked: Panels.openSettings("news")
                onScrolled: steps => root.turn(steps > 0 ? -1 : 1)

                Row {
                    spacing: Styling.spacing.section

                    StyledText {
                        text: item.modelData.name
                        color: Styling.colors.textMuted
                        font.pixelSize: Styling.fonts.subtitle
                    }

                    StyledText {
                        text: Markets.price(item.modelData.symbol)
                        font.pixelSize: Styling.fonts.subtitle
                    }

                    StyledText {
                        text: Markets.change(item.modelData.symbol)
                        color: item.direction > 0 ? Styling.colors.success : item.direction < 0 ? Styling.colors.danger : Styling.colors.textMuted
                        font.pixelSize: Styling.fonts.subtitle
                    }
                }
            }
        }
    }
}
