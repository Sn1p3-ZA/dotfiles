import QtQuick

import qs.modules.theme
import qs.modules.ui
import qs.services

// The tablet, with the part of it that is used. Drag the part, or its corner.
Item {
    id: root

    required property string name
    readonly property var tablet: Tablets.of(name)
    readonly property var area: Tablets.areaOf(tablet)
    readonly property real ratio: Math.min(width / tablet.width, 220 / tablet.height)

    width: parent ? parent.width : 0
    height: tablet.height * ratio

    Rectangle {
        id: board
        anchors.horizontalCenter: parent.horizontalCenter
        width: root.tablet.width * root.ratio
        height: parent.height
        radius: Styling.radii.small
        color: Styling.colors.surfaceCard
        border.width: 1
        border.color: Styling.colors.borderSubtle

        Rectangle {
            id: part

            // While dragging this holds the new area, and it is saved at the end
            property var moving: null
            readonly property var shown: moving || root.area

            x: shown.x * root.ratio
            y: shown.y * root.ratio
            width: shown.w * root.ratio
            height: shown.h * root.ratio
            radius: Styling.radii.small
            color: Styling.colors.surfaceRaised
            border.width: 2
            border.color: Styling.colors.accent

            StyledText {
                anchors.centerIn: parent
                text: `${Math.round(part.shown.w)} × ${Math.round(part.shown.h)} mm`
                color: Styling.colors.textMuted
            }

            Grip {
                anchors.fill: parent
                cursorShape: Qt.SizeAllCursor
                change: (start, dx, dy) => ({ x: start.x + dx, y: start.y + dy, w: start.w, h: start.h })
            }

            Rectangle {
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: 2
                width: 16
                height: 16
                radius: Styling.radii.small
                color: Styling.colors.accent

                Grip {
                    anchors.fill: parent
                    cursorShape: Qt.SizeFDiagCursor
                    change: (start, dx, dy) => {
                        const t = root.tablet
                        let w = Math.max(20, Math.min(t.width - start.x, start.w + dx))
                        let h = Math.max(20, Math.min(t.height - start.y, start.h + dy))
                        if (t.keep) {
                            const shape = Tablets.shapeOf(t.output)
                            w = Math.min(Math.max(w, h * shape), t.width - start.x, (t.height - start.y) * shape)
                            h = w / shape
                        }
                        return { x: start.x, y: start.y, w: w, h: h }
                    }
                }
            }
        }
    }

    component Grip: MouseArea {
        property var change
        property var start: null
        property point from

        preventStealing: true // from the page, which scrolls
        onPressed: mouse => {
            from = mapToItem(board, mouse.x, mouse.y)
            start = root.area
        }
        onPositionChanged: mouse => {
            if (start) {
                const now = mapToItem(board, mouse.x, mouse.y)
                part.moving = Tablets.fit(root.tablet, change(start, (now.x - from.x) / root.ratio, (now.y - from.y) / root.ratio))
            }
        }
        onReleased: {
            if (part.moving) {
                Tablets.set(root.name, { area: part.moving })
            }
            start = null
            part.moving = null
        }
        onCanceled: {
            start = null
            part.moving = null
        }
    }
}
