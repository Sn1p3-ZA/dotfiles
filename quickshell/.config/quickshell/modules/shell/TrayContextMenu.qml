import QtQuick
import QtQml.Models
import Quickshell

import qs.modules.state
import qs.modules.ui

PanelSurface {
    name: "tray"
    offsetX: Panels.trayX
    panelWidth: 220
    padding: 6

    content: Column {
        id: entries
        spacing: 2

        QsMenuOpener {
            id: menuOpener
            menu: Panels.trayMenu
        }

        Instantiator {
            model: menuOpener.children

            delegate: MenuItem {
                property var entry: modelData

                width: entries.width
                separator: entry ? entry.isSeparator : false
                text: entry && !entry.isSeparator ? entry.text : ""
                iconSource: entry && !entry.isSeparator && entry.icon ? entry.icon : ""
                enabled: entry && !entry.isSeparator ? entry.enabled : false

                onClicked: {
                    if (entry) {
                        entry.triggered()
                    }
                    Panels.close()
                }
            }

            onObjectAdded: function(index, object) {
                object.parent = entries
            }
            onObjectRemoved: function(index, object) {
                object.parent = null
            }
        }
    }
}
