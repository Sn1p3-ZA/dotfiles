pragma Singleton

import QtQuick
import Quickshell

import qs.services

Singleton {
    readonly property date now: clock.date
    readonly property string time: Qt.formatDateTime(now, Config.bar.clock24 ? "HH:mm" : "h:mm AP")
    readonly property string date: Qt.formatDateTime(now, "ddd d MMM")

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }
}
