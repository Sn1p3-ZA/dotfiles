import QtQuick
import QtQuick.Controls as Controls
import qs.modules.theme

Controls.Popup {
    id: root

    property string title: ""
    property int maxWidth: Styling.sizes.modalMaxWidth
    default property alias body: bodyColumn.data
    property alias footer: footerRow.data

    modal: true
    focus: true
    closePolicy: Controls.Popup.CloseOnEscape | Controls.Popup.CloseOnPressOutside
    padding: Styling.spacing.panelInner
    width: Math.min(maxWidth, parent ? parent.width - 40 : maxWidth)
    anchors.centerIn: parent

    background: Rectangle {
        color: Styling.colors.surfaceCard
        radius: Styling.radii.panel
        border.color: Styling.colors.borderSubtle
        border.width: Styling.controls.borderWidth
    }

    contentItem: Column {
        width: root.availableWidth
        spacing: Styling.spacing.panel

        Label {
            visible: root.title !== ""
            variant: "section"
            text: root.title
            width: parent.width
        }

        Column {
            id: bodyColumn
            width: parent.width
            spacing: Styling.spacing.panel
        }

        Row {
            id: footerRow
            spacing: Styling.spacing.workspace
            layoutDirection: Qt.RightToLeft
            width: parent.width
        }
    }
}
