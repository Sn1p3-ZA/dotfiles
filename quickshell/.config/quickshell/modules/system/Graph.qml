import QtQuick
import QtQuick.Shapes

import qs.modules.theme
import qs.modules.ui

// A line of values from 0 to 1, newest on the right
Column {
    id: root

    property string title: ""
    property string detail: ""
    property var values: []
    property int room: 60 // how many values fit

    width: parent ? parent.width : 0
    spacing: Styling.spacing.tight

    Item {
        width: parent.width
        height: name.height

        StyledText {
            id: name
            text: root.title
            font.bold: true
        }

        StyledText {
            anchors.right: parent.right
            text: root.detail
            color: Styling.colors.textMuted
        }
    }

    Rectangle {
        id: field
        width: parent.width
        height: 56
        radius: Styling.radii.small
        color: Styling.colors.surfaceCard
        clip: true

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: Styling.colors.accent
                strokeWidth: 2
                fillColor: Qt.alpha(Styling.colors.accent, 0.2)

                PathPolyline {
                    path: {
                        const step = field.width / (root.room - 1)
                        const x = i => field.width - (root.values.length - 1 - i) * step
                        const points = root.values.map((v, i) => Qt.point(x(i), 4 + (1 - Math.max(0, Math.min(1, v))) * (field.height - 8)))
                        if (points.length < 2) {
                            return []
                        }
                        // Down past the edge and back, so the outline is only seen on top
                        return [Qt.point(x(0), field.height + 4)].concat(points, [Qt.point(field.width + 4, points[points.length - 1].y), Qt.point(field.width + 4, field.height + 4)])
                    }
                }
            }
        }
    }
}
