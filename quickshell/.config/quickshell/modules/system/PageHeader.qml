import QtQuick

import qs.modules.state
import qs.modules.theme
import qs.modules.ui

// Back button, title and optional controls on the right
Item {
    id: root

    property string title: ""
    property string settingsPage: "" // adds a button that opens this page of Settings

    // The Settings window shows some of these pages too, without the panel around them
    readonly property bool inPanel: Panels.current === "system"
    default property alias controls: slot.data

    // Settings has its own titles
    visible: inPanel || slot.children.length > 0
    width: parent ? parent.width : 0
    implicitHeight: Styling.controls.height

    IconButton {
        id: back
        visible: root.inPanel
        anchors.verticalCenter: parent.verticalCenter
        iconName: "arrow-left"
        onClicked: Panels.page = ""
    }

    StyledText {
        anchors.left: root.inPanel ? back.right : parent.left
        anchors.leftMargin: root.inPanel ? Styling.spacing.workspace : 0
        anchors.verticalCenter: parent.verticalCenter
        text: root.title
        font.pixelSize: Styling.fonts.bar
        font.bold: true
    }

    IconButton {
        id: gear
        visible: root.inPanel && root.settingsPage !== ""
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        iconName: "settings"
        iconWidth: 16
        iconHeight: 16
        iconColor: Styling.colors.textMuted
        toolTipText: "Settings"
        onClicked: Panels.openSettings(root.settingsPage)
    }

    Row {
        id: slot
        anchors.right: gear.visible ? gear.left : parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: Styling.spacing.section
    }
}
