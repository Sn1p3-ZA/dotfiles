import QtQuick

import qs.modules.shell
import qs.modules.state
import qs.services

// The right menu. Panels.page picks what it shows.
PanelSurface {
    id: root

    name: "system"
    side: "right"
    panelWidth: 400

    content: Loader {
        Component.onCompleted: Comfort.refresh()

        sourceComponent: ({
            wifi: wifiPage,
            bluetooth: bluetoothPage,
            phones: phonesPage,
            cloud: cloudPage,
            vpn: vpnPage,
            sound: soundPage,
            notifications: notificationsPage,
            brightness: brightnessPage,
            focus: focusPage,
            load: loadPage
        })[Panels.page] || mainPage
    }

    Component {
        id: mainPage
        MainPage {}
    }

    Component {
        id: wifiPage
        WifiPage {}
    }

    Component {
        id: bluetoothPage
        BluetoothPage {}
    }

    Component {
        id: phonesPage
        PhonesPage {}
    }

    Component {
        id: cloudPage
        CloudPage {}
    }

    Component {
        id: vpnPage
        VpnPage {}
    }

    Component {
        id: soundPage
        SoundPage {}
    }

    Component {
        id: brightnessPage
        BrightnessPage {}
    }

    Component {
        id: focusPage
        FocusPage {}
    }

    Component {
        id: loadPage
        LoadPage {}
    }

    Component {
        id: notificationsPage
        NotificationsPage {}
    }
}
