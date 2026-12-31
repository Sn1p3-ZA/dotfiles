import QtQuick
import qs.modules.theme

Rectangle {
    id: root

    property string text: ""
    property string severity: "neutral"
    property color badgeColor: Styling.severityColor(severity)

    implicitWidth: label.implicitWidth + Styling.spacing.section * 2
    implicitHeight: Math.max(18, label.implicitHeight + Styling.spacing.tight * 2)
    radius: height / 2
    color: root.badgeColor

    StyledText {
        id: label
        anchors.centerIn: parent
        text: root.text
        color: Styling.severityOnColor(root.severity)
        font.pixelSize: Styling.fonts.micro
        font.bold: true
    }
}
