import QtQuick
import qs.modules.theme

Item {
    id: root

    property string iconName: ""
    property color iconColor: Styling.colors.textPrimary
    property int iconWidth: Styling.sizes.icon
    property int iconHeight: Styling.sizes.icon
    property string variant: "icon"
    property bool enabled: true
    property string toolTipText: ""

    implicitWidth: Styling.controls.iconButtonSize
    implicitHeight: Styling.controls.iconButtonSize

    signal clicked

    Button {
        id: btn
        anchors.fill: parent
        variant: root.variant
        enabled: root.enabled
        onClicked: root.clicked()

        // The button stretches its content item, so the icon sits inside one
        contentItem: Item {
            IconHandler {
                anchors.centerIn: parent
                iconName: root.iconName
                iconWidth: root.iconWidth
                iconHeight: root.iconHeight
                iconColor: root.enabled ? root.iconColor : Styling.colors.textDisabled
            }
        }
    }

    ToolTip {
        parent: btn
        visible: root.toolTipText !== "" && btn.hovered
        text: root.toolTipText
        delay: 400
    }
}
