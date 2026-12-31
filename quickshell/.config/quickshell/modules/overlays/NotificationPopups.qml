import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Wayland

import qs.modules.notes
import qs.modules.state
import qs.modules.system
import qs.modules.theme
import qs.services

// Up to three at the top right of the main monitor. Older ones wait their turn.
// Reminders from Notes go first, also during Do Not Disturb.
LazyLoader {
    id: root

    // The open right menu already lists them
    active: (Notifications.popups.length > 0 || Notes.ringing.length > 0) && !Notifications.sharing && Panels.current !== "system"

    component: PanelWindow {
        screen: Monitors.mainScreen
        color: "transparent"
        exclusiveZone: 0
        implicitWidth: 380
        implicitHeight: Math.max(1, stack.implicitHeight)
        WlrLayershell.namespace: "quickshell:notifications"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: Notifications.replying ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        anchors {
            top: true
            left: Config.notifications.position === "left"
            right: Config.notifications.position === "right"
        }

        margins {
            top: Styling.sizes.gap
            left: Styling.sizes.gap
            right: Styling.sizes.gap
        }

        Column {
            id: stack
            width: parent.width
            spacing: Styling.spacing.workspace

            Repeater {
                id: reminders
                model: ScriptModel {
                    values: Notes.ringing.slice(0, 3).map(n => n.id)
                }

                ReminderPopup {
                    required property string modelData
                    width: stack.width
                    noteId: modelData
                }
            }

            Repeater {
                model: ScriptModel {
                    values: Notifications.firstPopups(3 - reminders.count)
                }

                NotificationCard {
                    id: card

                    required property var modelData

                    width: stack.width
                    item: modelData
                    popup: true

                    Timer {
                        // Apps give seconds; most leave it to us
                        interval: card.item.expireTimeout > 0 ? Math.max(3000, card.item.expireTimeout * 1000) : Math.max(2, Config.notifications.seconds) * 1000
                        running: !card.critical && !card.hovered && !card.replying
                        onTriggered: Notifications.hidePopup(card.item)
                    }
                }
            }
        }
    }
}
