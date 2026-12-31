import QtQuick
import Quickshell
import Quickshell.Wayland

import qs.modules.theme
import qs.services

// One bar per monitor: the full one on the main monitor, a slim one elsewhere.
Variants {
    model: Quickshell.screens

    PanelWindow {
        id: window

        required property var modelData

        screen: modelData
        color: "transparent"
        implicitHeight: Styling.sizes.barHeight + Styling.sizes.gap
        WlrLayershell.namespace: "quickshell:bar"

        anchors {
            top: true
            left: true
            right: true
        }

        IdleInhibitor {
            window: window
            enabled: Comfort.stayAwake && Monitors.mainScreen === window.modelData
        }

        BarContent {
            anchors.fill: parent
            anchors.topMargin: Styling.sizes.gap
            anchors.leftMargin: Styling.sizes.gap
            anchors.rightMargin: Styling.sizes.gap
            screen: window.modelData
            full: Monitors.mainScreen === window.modelData
        }
    }
}
