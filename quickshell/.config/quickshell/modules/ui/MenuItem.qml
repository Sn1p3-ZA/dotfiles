import QtQuick
import qs.modules.theme

Item {
    id: root

    property string text: ""
    property string iconSource: ""
    property string iconName: "" // from assets/icons
    property string detail: ""
    property bool highlighted: false
    property bool separator: false
    property bool enabled: true

    signal clicked

    width: parent ? parent.width : implicitWidth
    implicitHeight: separator ? 9 : Styling.controls.height
    implicitWidth: 180
    activeFocusOnTab: !separator && enabled
    Keys.onReturnPressed: clicked()
    Keys.onSpacePressed: clicked()

    Rectangle {
        visible: root.separator
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: Styling.spacing.tight
        anchors.rightMargin: Styling.spacing.tight
        height: 1
        color: Styling.colors.borderSubtle
    }

    Rectangle {
        visible: !root.separator
        anchors.fill: parent
        radius: Styling.radii.menuItem
        color: (root.highlighted || hover.hovered || root.activeFocus) && root.enabled
            ? Styling.colors.hoverHighlight
            : Styling.colors.transparent

        Behavior on color {
            ColorAnimation {
                duration: Styling.animation.hoverFast
            }
        }
    }

    Row {
        visible: !root.separator
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        spacing: Styling.spacing.section

        Image {
            visible: root.iconSource !== ""
            source: root.iconSource
            width: 16
            height: 16
            anchors.verticalCenter: parent.verticalCenter
            fillMode: Image.PreserveAspectFit
            smooth: true
            mipmap: true
            sourceSize.width: 16
            sourceSize.height: 16
        }

        IconHandler {
            visible: root.iconName !== ""
            anchors.verticalCenter: parent.verticalCenter
            iconName: root.iconName
            iconWidth: 16
            iconHeight: 16
            iconColor: Styling.colors.textSecondary
        }

        StyledText {
            text: root.text
            color: root.enabled ? Styling.colors.textPrimary : Styling.colors.textFaint
            font.pixelSize: Styling.fonts.tooltip
            elide: Text.ElideRight
            width: parent.width - (root.iconSource !== "" || root.iconName !== "" ? 24 : 0) - (hint.visible ? hint.width + Styling.spacing.section : 0)
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    StyledText {
        id: hint
        visible: root.detail !== "" && !root.separator
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        text: root.detail
        color: Styling.colors.textMuted
        font.pixelSize: Styling.fonts.small
    }

    HoverHandler {
        id: hover
        enabled: !root.separator && root.enabled
    }

    TapHandler {
        enabled: !root.separator && root.enabled
        onTapped: root.clicked()
    }
}
