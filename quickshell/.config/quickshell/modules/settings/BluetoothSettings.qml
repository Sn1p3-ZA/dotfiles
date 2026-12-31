import QtQuick

import qs.modules.system
import qs.modules.theme
import qs.modules.ui
import qs.services

SettingsPage {
    title: "Bluetooth"
    description: "Devices you have paired connect by themselves when they are near"

    Group {
        BluetoothPage {
            width: parent.width
        }
    }
}
