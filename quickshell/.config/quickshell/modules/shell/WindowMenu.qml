import QtQuick
import Quickshell
import Quickshell.Hyprland

import qs.modules.state
import qs.modules.theme
import qs.modules.ui
import qs.services

// Right-click menu of the window title
PanelSurface {
    id: root

    name: "window"
    offsetX: Panels.windowX
    panelWidth: 240
    padding: 6

    readonly property string windowClass: {
        const window = Hyprland.toplevels.values.find(t => t.address === Panels.windowAddress)
        return window ? window.lastIpcObject.class || "" : ""
    }

    function act(call, options) {
        Hyprland.dispatch(`hl.dsp.window.${call}({ ${options}window = "address:0x${Panels.windowAddress}" })`)
        Panels.close()
    }

    content: Column {
        spacing: 2

        MenuItem {
            text: "Float or tile"
            onClicked: root.act("float", 'action = "toggle", ')
        }

        MenuItem {
            text: "Fullscreen"
            onClicked: root.act("fullscreen", 'action = "toggle", ')
        }

        MenuItem {
            separator: true
        }

        StyledText {
            leftPadding: 10
            text: "Move to workspace"
            color: Styling.colors.textMuted
        }

        Flow {
            width: parent.width
            leftPadding: 6
            spacing: 2

            Repeater {
                model: Monitors.choices

                Button {
                    required property int modelData
                    width: 36
                    size: "sm"
                    variant: "ghost"
                    text: modelData
                    onClicked: root.act("move", `workspace = "${modelData}", follow = false, `)
                }
            }
        }

        MenuItem {
            separator: true
        }

        MenuItem {
            readonly property var app: Apps.ofWindow(root.windowClass)
            visible: app !== null
            height: visible ? implicitHeight : 0
            text: app && Apps.isPinned(app.id) ? "Unpin from menu" : "Pin to menu"
            onClicked: {
                Apps.togglePin(app.id)
                Panels.close()
            }
        }

        MenuItem {
            text: "Close"
            onClicked: root.act("close", "")
        }
    }
}
