import QtQuick
import Quickshell
import Quickshell.Wayland

import qs.modules.state
import qs.modules.theme
import qs.modules.ui
import qs.services

// Shows the level for a moment whenever the volume, microphone or brightness changes,
// or a few words from Panels.say()
Scope {
    id: root

    property bool shown: false
    property string kind: "volume" // volume, mic, brightness or words
    readonly property bool mic: kind === "mic"
    readonly property bool words: kind === "words"
    property string saidIcon: ""
    property string saidText: ""
    property var screen: null
    // Values arrive one by one at login; those are not changes
    property bool armed: false

    readonly property bool muted: kind === "brightness" ? false : mic ? Audio.micMuted : Audio.muted
    readonly property real level: kind === "brightness" ? Brightness.average / 100 : mic ? Audio.micVolume : Audio.volume

    function show(what) {
        if (!armed || (Panels.current === "system" && what !== "words")) {
            return
        }
        kind = what
        if (!shown) {
            screen = Panels.focusedScreen()
        }
        shown = true
        hide.restart()
    }

    Timer {
        interval: 2000
        running: true
        onTriggered: root.armed = true
    }

    Timer {
        id: hide
        interval: 1400
        onTriggered: root.shown = false
    }

    Connections {
        target: Audio

        function onVolumeChanged() {
            root.show("volume")
        }

        function onMutedChanged() {
            root.show("volume")
        }

        function onMicVolumeChanged() {
            root.show("mic")
        }

        function onMicMutedChanged() {
            root.show("mic")
        }
    }

    Connections {
        target: Brightness

        function onChangedByKey() {
            root.show("brightness")
        }
    }

    Connections {
        target: Panels

        function onSaid(icon, text) {
            root.saidIcon = icon
            root.saidText = text
            root.show("words")
        }
    }

    LazyLoader {
        active: root.shown

        component: PanelWindow {
            screen: root.screen
            color: "transparent"
            exclusiveZone: 0
            implicitWidth: root.words ? Math.min(600, message.implicitWidth + 68) : 260
            implicitHeight: 48
            mask: Region {}
            WlrLayershell.namespace: "quickshell:volume"
            WlrLayershell.layer: WlrLayer.Overlay

            anchors.bottom: true
            margins.bottom: 60

            Rectangle {
                anchors.fill: parent
                radius: Styling.radii.panel
                color: Styling.colors.panelBackground
                border.width: Styling.controls.borderWidth
                border.color: Styling.colors.borderSubtle

                IconHandler {
                    id: icon
                    anchors.left: parent.left
                    anchors.leftMargin: Styling.spacing.barContent
                    anchors.verticalCenter: parent.verticalCenter
                    iconName: root.words ? root.saidIcon : root.kind === "brightness" ? "sun" : root.mic ? (root.muted ? "mic-off" : "mic") : (root.muted ? "volume-x" : "volume-2")
                }

                StyledText {
                    id: message
                    visible: root.words
                    anchors.left: icon.right
                    anchors.leftMargin: Styling.spacing.panelInner
                    anchors.right: parent.right
                    anchors.rightMargin: Styling.spacing.barContent
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.words ? root.saidText : ""
                    font.pixelSize: Styling.fonts.subtitle
                    elide: Text.ElideRight
                }

                Rectangle {
                    visible: !root.words
                    anchors.left: icon.right
                    anchors.right: percent.left
                    anchors.leftMargin: Styling.spacing.panelInner
                    anchors.verticalCenter: parent.verticalCenter
                    height: 6
                    radius: 3
                    color: Styling.colors.buttonSurface

                    Rectangle {
                        width: parent.width * Math.min(1, root.level)
                        height: parent.height
                        radius: parent.radius
                        color: root.muted ? Styling.colors.textInactive : Styling.colors.accent
                    }
                }

                StyledText {
                    id: percent
                    visible: !root.words
                    anchors.right: parent.right
                    anchors.rightMargin: Styling.spacing.barContent
                    anchors.verticalCenter: parent.verticalCenter
                    width: 48
                    horizontalAlignment: Text.AlignRight
                    text: root.muted ? "Muted" : Math.round(root.level * 100) + "%"
                }
            }
        }
    }
}
