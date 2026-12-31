import QtQuick
import qs.modules.theme

Rectangle {
    id: root

    property string text: ""
    property string severity: "warning"
    property bool dismissible: false

    signal dismissed

    visible: text !== ""
    width: parent ? parent.width : implicitWidth
    implicitHeight: row.implicitHeight + Styling.spacing.section * 2
    radius: Styling.radii.small
    color: Styling.colors.surfaceRaised
    border.width: Styling.controls.borderWidth
    border.color: Styling.severityColor(severity)

    Row {
        id: row
        anchors.fill: parent
        anchors.margins: Styling.spacing.section
        spacing: Styling.spacing.section

        Rectangle {
            width: 4
            height: parent.height
            radius: 2
            color: Styling.severityColor(root.severity)
        }

        StyledText {
            width: parent.width - (root.dismissible ? 28 : 8)
            text: root.text
            color: Styling.colors.textPrimary
            font.pixelSize: Styling.fonts.caption
            wrapMode: Text.WordWrap
            anchors.verticalCenter: parent.verticalCenter
        }

        IconButton {
            visible: root.dismissible
            iconName: "x"
            iconWidth: 16
            iconHeight: 16
            onClicked: {
                root.dismissed()
                root.text = ""
            }
        }
    }
}
