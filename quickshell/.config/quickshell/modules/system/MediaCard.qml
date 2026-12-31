import QtQuick
import QtQuick.Layouts

import qs.modules.state
import qs.modules.theme
import qs.modules.ui
import qs.services

Rectangle {
    id: root

    readonly property var player: MprisPlayer

    implicitHeight: 88
    radius: Styling.radii.card
    color: Styling.colors.surfaceCard

    Component.onCompleted: MprisPlayer.monitoringEnabled = true
    Component.onDestruction: MprisPlayer.monitoringEnabled = false

    Rectangle {
        id: art
        x: Styling.spacing.workspace
        anchors.verticalCenter: parent.verticalCenter
        width: 72
        height: 72
        radius: Styling.radii.small
        color: Styling.colors.surfaceRaised
        clip: true

        IconHandler {
            anchors.centerIn: parent
            iconName: "music"
            iconWidth: 28
            iconHeight: 28
            iconColor: Styling.colors.textInactive
        }

        Image {
            anchors.fill: parent
            source: root.player.trackArtUrl
            fillMode: Image.PreserveAspectCrop
        }

        MouseArea {
            anchors.fill: parent
            enabled: root.player.canOpenApp
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: {
                root.player.openApp()
                Panels.close()
            }
        }
    }

    ColumnLayout {
        anchors.left: art.right
        anchors.right: buttons.left
        anchors.margins: Styling.spacing.panel
        anchors.verticalCenter: parent.verticalCenter
        spacing: Styling.spacing.tight

        StyledText {
            Layout.fillWidth: true
            text: root.player.trackTitle
            font.pixelSize: Styling.fonts.subtitle
            font.bold: true
            elide: Text.ElideRight
        }

        StyledText {
            Layout.fillWidth: true
            text: root.player.trackArtist
            color: Styling.colors.textSecondary
            elide: Text.ElideRight
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.topMargin: Styling.spacing.tight
            visible: root.player.length > 0
            implicitHeight: 4
            color: Styling.colors.buttonSurface
            radius: Styling.radii.progress

            Rectangle {
                width: parent.width * Math.min(1, root.player.getPositionPercent() / 100)
                height: parent.height
                color: Styling.colors.accent
                radius: parent.radius
            }

            MouseArea {
                anchors.fill: parent
                anchors.margins: -6
                onClicked: mouse => {
                    const fraction = Math.max(0, Math.min(1, (mouse.x - 6) / parent.width))
                    root.player.setPosition(fraction * root.player.length)
                }
            }
        }

        StyledText {
            visible: root.player.length > 0
            text: `${root.player.formatTime(root.player.position)} / ${root.player.formatTime(root.player.length)}`
            color: Styling.colors.textMuted
            font.pixelSize: Styling.fonts.micro
        }
    }

    Row {
        id: buttons
        anchors.right: parent.right
        anchors.rightMargin: Styling.spacing.workspace
        anchors.verticalCenter: parent.verticalCenter

        IconButton {
            iconName: "skip-back"
            enabled: root.player.canGoPrevious
            onClicked: root.player.previous()
        }

        IconButton {
            iconName: root.player.isPlaying ? "pause" : "play"
            enabled: root.player.canTogglePlaying
            onClicked: root.player.togglePlaying()
        }

        IconButton {
            iconName: "skip-forward"
            enabled: root.player.canGoNext
            onClicked: root.player.next()
        }
    }
}
