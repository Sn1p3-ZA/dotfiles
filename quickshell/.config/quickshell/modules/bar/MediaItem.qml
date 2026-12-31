import QtQuick

import qs.modules.state
import qs.modules.theme
import qs.modules.ui
import qs.services

BarItem {
    id: root

    required property var screen
    property real maxWidth: 360
    property bool wanted: true

    readonly property bool shown: wanted && MprisPlayer.hasPlayer && maxWidth > 60
    visible: shown
    tooltip: title.truncated ? title.text : ""
    onClicked: Panels.toggle("system", screen)
    onRightClicked: MprisPlayer.togglePlaying()
    onScrolled: steps => steps > 0 ? MprisPlayer.previous() : MprisPlayer.next()

    Row {
        spacing: Styling.spacing.section

        IconHandler {
            anchors.verticalCenter: parent.verticalCenter
            iconName: MprisPlayer.isPlaying ? "music" : "pause"
            iconWidth: 16
            iconHeight: 16
            iconColor: Styling.colors.textMuted
        }

        StyledText {
            id: title
            width: Math.max(0, Math.min(implicitWidth, root.maxWidth - 32))
            text: {
                if (MprisPlayer.isStream) {
                    return `${MprisPlayer.trackTitle} on ${MprisPlayer.streamPlatform}`
                }
                return [MprisPlayer.trackTitle, MprisPlayer.trackArtist].filter(t => t !== "").join(" · ")
            }
            color: MprisPlayer.isPlaying ? Styling.colors.textPrimary : Styling.colors.textMuted
            font.pixelSize: Styling.fonts.subtitle
            elide: Text.ElideRight
        }
    }
}
