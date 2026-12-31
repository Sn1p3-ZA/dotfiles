import QtQuick

import qs.modules.shell
import qs.modules.state
import qs.modules.theme
import qs.modules.ui
import qs.services

// Month, weather, second clock, countdowns and timers. An agenda can go below the month once
// there is a calendar again.
PanelSurface {
    name: "calendar"
    side: "center"
    panelWidth: 380

    content: Column {
        id: root

        spacing: Styling.spacing.barContent
        focus: true
        Keys.onLeftPressed: month.turn(-1)
        Keys.onRightPressed: month.turn(1)

        Component.onCompleted: Weather.refresh()

        MonthGrid {
            id: month
            width: parent.width
        }

        WeatherCard {
            width: parent.width
        }

        SecondClock {
            width: parent.width
        }

        CountdownList {
            visible: Config.calendar.countdowns
            width: parent.width
        }

        TimerList {
            width: parent.width
        }
    }
}
