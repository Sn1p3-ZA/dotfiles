import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

import qs.modules.state
import qs.modules.theme
import qs.modules.ui
import qs.services

// Alt+Tab: small pictures of each workspace in use, with every window's icon where
// that window sits. Most recently used first, so a quick tap goes back one.
//
// Tab moves on while Alt is held, and letting go of Alt switches. Hyprland sends
// these through the global shortcuts below; see keybinds.lua.
Scope {
    id: root

    property bool open: false
    property bool visibleYet: false // short taps should not flash the picture
    property var screen: null
    property var ids: []            // fixed while open
    property int index: 0
    property var recent: []         // workspace ids, latest first

    readonly property var selected: workspaceOf(ids[index])

    function workspaceOf(id) {
        return Hyprland.workspaces.values.find(w => w.id === id) || null
    }

    function remember() {
        const now = Hyprland.focusedWorkspace
        if (now && now.id > 0) {
            recent = [now.id].concat(recent.filter(id => id !== now.id))
        }
    }

    function windowsOf(workspace) {
        return workspace ? workspace.toplevels.values.filter(t => t.lastIpcObject.size && !t.lastIpcObject.hidden) : []
    }

    function show() {
        Panels.close()
        Hyprland.refreshToplevels()
        remember()
        const rank = id => recent.includes(id) ? recent.indexOf(id) : 1000 + id
        ids = Hyprland.workspaces.values
            .filter(w => w.id > 0 && (w.active || w.toplevels.values.length > 0))
            .map(w => w.id).sort((a, b) => rank(a) - rank(b))
        index = 0
        screen = Panels.focusedScreen()
        visibleYet = false
        open = true
        reveal.restart()
    }

    function step(by) {
        if (!open) {
            show()
        }
        if (ids.length > 0) {
            index = (index + by + ids.length) % ids.length
        }
    }

    function commit() {
        if (open) {
            open = false
            if (ids[index] !== undefined) {
                Hyprland.dispatch(`hl.dsp.focus({ workspace = ${ids[index]} })`)
            }
        }
    }

    function focusWindow(toplevel) {
        open = false
        Hyprland.dispatch(`hl.dsp.focus({ window = "address:0x${toplevel.address}" })`)
    }

    Component.onCompleted: remember()

    Connections {
        target: Hyprland

        function onFocusedWorkspaceChanged() {
            root.remember()
        }
    }

    // The window title in the bar opens this too
    Connections {
        target: Panels

        function onOverviewRequested() {
            root.show()
            reveal.stop()
            root.visibleYet = true
        }

        function onOverviewDismissed() {
            root.open = false
        }
    }

    Timer {
        id: reveal
        interval: 90
        onTriggered: root.visibleYet = true
    }

    GlobalShortcut {
        name: "overview-next"
        description: "Next workspace"
        onPressed: root.step(1)
    }

    GlobalShortcut {
        name: "overview-previous"
        description: "Previous workspace"
        onPressed: root.step(-1)
    }

    // Bound to Alt being let go, which Hyprland may report as either
    GlobalShortcut {
        name: "overview-commit"
        description: "Switch to the chosen workspace"
        onPressed: root.commit()
        onReleased: root.commit()
    }

    LazyLoader {
        active: root.open

        component: PanelWindow {
            id: window

            screen: root.screen
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "quickshell:overview"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            Rectangle {
                anchors.fill: parent
                visible: root.visibleYet
                color: Styling.colors.scrim
                focus: true

                Keys.onEscapePressed: root.open = false
                Keys.onReturnPressed: root.commit()
                Keys.onEnterPressed: root.commit()
                Keys.onLeftPressed: root.step(-1)
                Keys.onRightPressed: root.step(1)
                Keys.onTabPressed: root.step(1)
                Keys.onBacktabPressed: root.step(-1)
                Keys.onUpPressed: root.step(-grid.columns)
                Keys.onDownPressed: root.step(grid.columns)

                MouseArea {
                    anchors.fill: parent
                    onClicked: root.open = false
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: layout.width + Styling.spacing.barContent * 2
                    height: layout.height + Styling.spacing.barContent * 2
                    radius: Styling.radii.panel
                    color: Styling.colors.panelBackground
                    border.width: Styling.controls.borderWidth
                    border.color: Styling.colors.borderSubtle

                    MouseArea {
                        anchors.fill: parent
                    }

                    Column {
                        id: layout
                        anchors.centerIn: parent
                        spacing: Styling.spacing.panelInner

                        Grid {
                            id: grid

                            readonly property int cardWidth: 300

                            columns: Math.max(1, Math.min(root.ids.length, 5, Math.floor((window.width - 160) / (cardWidth + spacing))))
                            spacing: Styling.spacing.panelInner

                            Repeater {
                                model: root.ids

                                WorkspaceCard {
                                    required property int modelData
                                    required property int index

                                    width: grid.cardWidth
                                    workspace: root.workspaceOf(modelData)
                                    windows: root.windowsOf(workspace)
                                    selected: root.index === index
                                    onChosen: {
                                        root.index = index
                                        root.commit()
                                    }
                                    onWindowChosen: toplevel => root.focusWindow(toplevel)
                                }
                            }
                        }

                        StyledText {
                            width: grid.width
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            color: Styling.colors.textSecondary
                            font.pixelSize: Styling.fonts.subtitle
                            text: root.windowsOf(root.selected).map(t => t.title).join("  ·  ") || "Empty workspace"
                        }
                    }
                }
            }
        }
    }
}
