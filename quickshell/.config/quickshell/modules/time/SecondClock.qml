import QtQuick
import Quickshell.Io

import qs.modules.state
import qs.modules.theme
import qs.modules.ui
import qs.services

// The time in another place, chosen in Settings
SettingsRow {
    id: root

    readonly property string zone: Config.calendar.secondZone
    property bool known: false
    property int offset: 0 // minutes from UTC

    visible: zone !== "" && known
    label: zone.split("/").pop().replace(/_/g, " ")

    // The JavaScript here knows no time zones, so "date" gives the offset
    Process {
        running: root.zone !== ""
        environment: ({ TZ: root.zone })
        command: ["sh", "-c", "[ -f \"/usr/share/zoneinfo/$TZ\" ] && date +%z"]
        stdout: StdioCollector {
            onStreamFinished: {
                const match = /^([+-])(\d\d)(\d\d)/.exec(text)
                root.known = match !== null
                if (match) {
                    root.offset = (match[1] === "-" ? -1 : 1) * (Number(match[2]) * 60 + Number(match[3]))
                }
            }
        }
    }

    StyledText {
        anchors.verticalCenter: parent.verticalCenter
        font.pixelSize: Styling.fonts.bar
        text: Qt.formatDateTime(new Date(Time.now.getTime() + (root.offset + Time.now.getTimezoneOffset()) * 60000), Config.bar.clock24 ? "ddd HH:mm" : "ddd h:mm AP")
    }
}
