import QtQuick
import qs.modules.theme

Column {
    id: root

    property string title: ""
    property string description: ""
    default property alias content: body.data

    width: parent ? parent.width : implicitWidth
    spacing: Styling.spacing.section

    Column {
        width: parent.width
        spacing: Styling.spacing.tight
        visible: root.title !== "" || root.description !== ""

        Label {
            visible: root.title !== ""
            variant: "section"
            text: root.title
            width: parent.width
        }

        Label {
            visible: root.description !== ""
            variant: "muted"
            text: root.description
            width: parent.width
            wrapMode: Text.WordWrap
        }
    }

    Column {
        id: body
        width: parent.width
        spacing: Styling.spacing.panel
    }
}
