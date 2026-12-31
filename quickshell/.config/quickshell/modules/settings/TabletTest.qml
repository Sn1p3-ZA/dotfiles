import QtQuick

import qs.modules.theme
import qs.modules.ui

// A place to draw. The line is as thick as the pen presses.
Rectangle {
    id: root

    property real pressure: 0
    property var strokes: [] // lines still to be drawn, as [x1, y1, x2, y2, pressure]
    property var last: null

    width: parent ? parent.width : 0
    height: 180
    radius: Styling.radii.small
    color: Styling.colors.surfaceCard
    border.width: 1
    border.color: Styling.colors.borderSubtle
    clip: true

    function clear() {
        strokes = []
        const c = canvas.getContext("2d")
        c.clearRect(0, 0, canvas.width, canvas.height)
        canvas.requestPaint()
    }

    Canvas {
        id: canvas
        anchors.fill: parent
        onPaint: {
            const c = getContext("2d")
            c.strokeStyle = Styling.colors.accent
            c.lineCap = "round"
            for (const s of root.strokes) {
                c.lineWidth = 0.5 + s[4] * 14
                c.beginPath()
                c.moveTo(s[0], s[1])
                c.lineTo(s[2], s[3])
                c.stroke()
            }
            root.strokes = []
        }
    }

    // Keeps the page from scrolling under the pen
    MouseArea {
        anchors.fill: parent
        preventStealing: true
    }

    PointHandler {
        onPointChanged: {
            if (!active) {
                root.last = null
                return
            }
            const now = point.position
            root.pressure = point.pressure
            if (root.last) {
                root.strokes.push([root.last.x, root.last.y, now.x, now.y, point.pressure])
                canvas.requestPaint()
            }
            root.last = Qt.point(now.x, now.y)
        }
    }

    StyledText {
        x: Styling.spacing.panel
        y: Styling.spacing.section
        text: root.last ? `Pressure ${Math.round(root.pressure * 100)}%` : "Draw here to try the pressure"
        color: Styling.colors.textMuted
    }
}
