pragma Singleton

import Quickshell
import QtQuick

Singleton {
    id: root

    property string message: ""
    property string severity: "info"
    property string actionLabel: ""
    signal actionTriggered

    function show(msg, sev, action) {
        message = msg || ""
        severity = sev || "info"
        actionLabel = action || ""
    }

    function clear() {
        message = ""
        actionLabel = ""
        severity = "info"
    }

    function triggerAction() {
        actionTriggered()
        clear()
    }
}
