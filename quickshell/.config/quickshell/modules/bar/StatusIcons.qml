import QtQuick
import Quickshell.Bluetooth

import qs.modules.state
import qs.modules.theme
import qs.modules.ui
import qs.services

// Icons with nothing to say are hidden.
Row {
    id: root

    required property var screen
    readonly property bool shown: true
    readonly property var headsets: Bluetooth.devices.values.filter(d => d.connected)

    BarItem {
        visible: Capture.recording
        tooltip: "Recording. Click to stop"
        onClicked: Capture.stop()

        Row {
            spacing: Styling.spacing.section

            IconHandler {
                iconName: "circle-stop"
                iconColor: Styling.colors.danger
            }

            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: Math.floor(Capture.seconds / 60) + ":" + String(Capture.seconds % 60).padStart(2, "0")
                font.pixelSize: Styling.fonts.subtitle
            }
        }
    }

    BarItem {
        visible: Health.problems.length > 0
        tooltip: Health.problems.map(p => p.text).join("\n")
        onClicked: Panels.openSettings("about")

        IconHandler {
            iconName: Health.problems.length > 0 ? Health.actions[Health.problems[0].kind].icon : "info"
            iconColor: Styling.colors.warning
        }
    }

    BarItem {
        visible: Cloud.waiting > 0 || Cloud.broken.length > 0
        tooltip: Cloud.broken.map(a => `${a.name}: ${a.problem}`).concat(Cloud.waiting > 0 ? [`Cloud storage: ${Cloud.waiting} to upload`] : []).join("\n")
        onClicked: Panels.toggle("system", root.screen, "cloud")

        IconHandler {
            iconName: "cloud"
            iconColor: Cloud.broken.length > 0 ? Styling.colors.warning : Styling.colors.textPrimary
        }
    }

    BarItem {
        visible: Focus.active !== ""
        tooltip: Focus.titleOf(Focus.active) + " mode"
        onClicked: Panels.toggle("system", root.screen, "focus")

        IconHandler {
            iconName: Focus.icons[Focus.active] || "circle"
            iconColor: Styling.colors.accent
        }
    }

    BarItem {
        visible: Comfort.stayAwake
        tooltip: "Staying awake: the screen will not lock"
        onClicked: Panels.toggle("system", root.screen)

        IconHandler {
            iconName: "coffee"
        }
    }

    BarItem {
        visible: Notifications.sharing && !Capture.recording
        tooltip: "Your screen is being shared. Notification popups are hidden"

        IconHandler {
            iconName: "screen-share"
            iconColor: Styling.colors.warning
        }
    }

    BarItem {
        visible: Audio.micApps.length > 0
        tooltip: "Microphone in use by " + Audio.micApps.join(", ")

        IconHandler {
            iconName: "mic"
            iconColor: Styling.colors.warning
        }
    }

    BarItem {
        visible: Audio.ready
        tooltip: Audio.muted ? `${Audio.sinkName}, muted` : `${Audio.sinkName}, ${Math.round(Audio.volume * 100)}%`
        onClicked: Panels.toggle("system", root.screen)
        onRightClicked: Panels.toggle("system", root.screen, "sound")
        onMiddleClicked: Audio.toggleMute()
        onScrolled: steps => Audio.changeVolume(steps * 0.05)

        IconHandler {
            iconName: {
                if (Audio.muted) {
                    return "volume-x"
                }
                return Audio.volume > 0.5 ? "volume-2" : Audio.volume > 0 ? "volume-1" : "volume"
            }
            iconColor: Audio.muted ? Styling.colors.textMuted : Styling.colors.textPrimary
        }
    }

    BarItem {
        visible: root.headsets.length > 0
        tooltip: root.headsets.map(d => d.batteryAvailable ? `${d.name}, ${Math.round(d.battery * 100)}%` : d.name).join("\n")
        onClicked: Panels.toggle("system", root.screen)
        onRightClicked: Panels.toggle("system", root.screen, "bluetooth")

        IconHandler {
            iconName: "bluetooth"
        }
    }

    BarItem {
        tooltip: NetworkStatus.summary
        onClicked: Panels.toggle("system", root.screen)
        onRightClicked: Panels.toggle("system", root.screen, "wifi")

        IconHandler {
            iconName: NetworkStatus.icon
            iconColor: !NetworkStatus.connected || NetworkStatus.limited ? Styling.colors.warning : Styling.colors.textPrimary
        }
    }

    BarItem {
        tooltip: Notifications.doNotDisturb ? "Do Not Disturb" : Notifications.unread > 0 ? `${Notifications.unread} new` : "Notifications"
        onClicked: Panels.toggle("system", root.screen, "notifications")
        onRightClicked: Notifications.doNotDisturb = !Notifications.doNotDisturb

        Item {
            width: 20
            height: 20

            IconHandler {
                iconName: Notifications.doNotDisturb ? "bell-off" : "bell"
                iconColor: Notifications.doNotDisturb ? Styling.colors.textMuted : Styling.colors.textPrimary
            }

            Rectangle {
                visible: Notifications.unread > 0
                anchors.right: parent.right
                width: 8
                height: 8
                radius: 4
                color: Styling.colors.accent
                border.width: 1
                border.color: Styling.colors.panelBackground
            }
        }
    }
}
