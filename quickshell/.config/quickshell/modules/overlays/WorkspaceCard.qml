import QtQuick
import Quickshell.Widgets

import qs.modules.theme
import qs.modules.ui
import qs.services

// One workspace drawn to scale, with an icon in place of each window's contents
Item {
    id: root

    required property var workspace
    required property var windows
    required property bool selected

    signal chosen
    signal windowChosen(var toplevel)

    readonly property var monitor: workspace ? workspace.monitor : null
    // In the same units as window positions
    readonly property bool turned: !!monitor && (monitor.lastIpcObject.transform || 0) % 2 === 1
    readonly property real monitorWidth: monitor ? (turned ? monitor.height : monitor.width) / monitor.scale : 16
    readonly property real monitorHeight: monitor ? (turned ? monitor.width : monitor.height) / monitor.scale : 9
    readonly property real ratio: picture.width / monitorWidth

    // A maximised or fullscreen window hides the tiled ones behind it
    readonly property var covered: windows.some(w => w.lastIpcObject.fullscreen > 0)
        ? windows.filter(w => !(w.lastIpcObject.fullscreen > 0)) : []

    implicitHeight: picture.height + 30

    Rectangle {
        id: picture
        width: parent.width
        height: Math.round(width * root.monitorHeight / root.monitorWidth)
        radius: Styling.radii.card
        color: Styling.colors.shellBg
        clip: true

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.chosen()
        }

        Repeater {
            model: root.windows

            Rectangle {
                id: tile

                required property var modelData
                readonly property var info: modelData.lastIpcObject
                readonly property string icon: AppIcons.forClass(info.class || info.initialClass || "")

                x: Math.round((info.at[0] - root.monitor.x) * root.ratio)
                y: Math.round((info.at[1] - root.monitor.y) * root.ratio)
                z: info.fullscreen > 0 ? 2 : info.floating ? 1 : 0
                width: Math.round(info.size[0] * root.ratio)
                height: Math.round(info.size[1] * root.ratio)
                radius: Styling.radii.block
                color: hover.hovered ? Styling.colors.buttonSurface : Styling.colors.surfaceCard
                border.width: 1
                border.color: Styling.colors.borderStrong

                IconImage {
                    anchors.centerIn: parent
                    visible: tile.icon !== ""
                    implicitSize: Math.max(12, Math.min(48, Math.min(tile.width, tile.height) * 0.6))
                    source: tile.icon
                }

                // No icon: the first letter of the app's name
                StyledText {
                    anchors.centerIn: parent
                    visible: tile.icon === ""
                    text: (tile.info.class || tile.modelData.title || "?").charAt(0).toUpperCase()
                    font.pixelSize: Styling.fonts.title
                    font.bold: true
                }

                HoverHandler {
                    id: hover
                    cursorShape: Qt.PointingHandCursor
                }

                TapHandler {
                    onTapped: root.windowChosen(tile.modelData)
                }
            }
        }
    }

    // Icons of the windows that cannot be seen
    Row {
        anchors.bottom: picture.bottom
        anchors.bottomMargin: Styling.spacing.panel
        anchors.horizontalCenter: picture.horizontalCenter
        spacing: Styling.spacing.workspace

        Repeater {
            model: root.covered

            Item {
                id: small

                required property var modelData
                readonly property string appClass: modelData.lastIpcObject.class || modelData.lastIpcObject.initialClass || ""
                readonly property string icon: AppIcons.forClass(appClass)

                implicitWidth: 22
                implicitHeight: 22

                IconImage {
                    anchors.fill: parent
                    visible: small.icon !== ""
                    source: small.icon
                }

                StyledText {
                    anchors.centerIn: parent
                    visible: small.icon === ""
                    text: (small.appClass || "?").charAt(0).toUpperCase()
                    font.bold: true
                }

                HoverHandler {
                    cursorShape: Qt.PointingHandCursor
                }

                TapHandler {
                    onTapped: root.windowChosen(small.modelData)
                }
            }
        }
    }

    // Over the windows, so they cannot cover it
    Rectangle {
        anchors.fill: picture
        anchors.margins: -2
        radius: picture.radius + 2
        color: "transparent"
        border.width: root.selected ? 3 : 1
        border.color: root.selected ? Styling.colors.accent : Styling.colors.borderSubtle
    }

    Row {
        anchors.top: picture.bottom
        anchors.topMargin: Styling.spacing.workspace
        anchors.horizontalCenter: picture.horizontalCenter
        spacing: Styling.spacing.section

        StyledText {
            text: root.workspace ? root.workspace.id : ""
            font.pixelSize: Styling.fonts.workspace
            font.bold: true
            color: root.selected ? Styling.colors.accent : Styling.colors.textPrimary
        }

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: root.monitor ? root.monitor.name : ""
            color: Styling.colors.textMuted
        }
    }
}
