import QtQuick
import Quickshell
import Quickshell.Wayland

import qs.modules.state
import qs.modules.theme

// A panel that drops down from the bar. It exists only while open, and closes on
// Escape or a click outside.
//
// While open, every monitor gets an invisible layer below the bar that catches
// outside clicks. HyprlandFocusGrab is not used, because it gives the keyboard to
// the bar when the pointer is there, and Escape then stops working.
Scope {
    id: root

    required property string name
    property string side: "left" // left, center or right
    property real offsetX: -1    // distance from the left edge; overrides side
    property int panelWidth: 400
    property int padding: Styling.spacing.panelInner
    property bool middle: false     // in the middle of the screen, with the rest dimmed
    property bool fillHeight: false // from the bar to the bottom edge
    property Component content

    Variants {
        model: Panels.current === root.name ? Quickshell.screens : []

        PanelWindow {
            id: window

            required property var modelData
            readonly property bool hosting: Panels.screen === modelData

            screen: modelData
            color: "transparent"
            exclusionMode: ExclusionMode.Normal
            exclusiveZone: 0

            WlrLayershell.namespace: "quickshell:panel"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: hosting ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            Rectangle {
                anchors.fill: parent
                visible: root.middle
                color: Styling.colors.scrim
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                onPressed: Panels.close()
            }

            Loader {
                active: window.hosting
                focus: true
                y: root.middle ? Math.round((window.height - height) / 2) : Styling.sizes.gap
                x: {
                    const gap = Styling.sizes.gap
                    const last = window.width - root.panelWidth - gap
                    if (root.offsetX >= 0) {
                        return Math.max(gap, Math.min(root.offsetX, last))
                    }
                    if (root.side === "right") {
                        return last
                    }
                    return root.side === "center" || root.middle ? Math.round((window.width - root.panelWidth) / 2) : gap
                }

                sourceComponent: Rectangle {
                    implicitWidth: root.panelWidth
                    implicitHeight: root.fillHeight ? window.height - Styling.sizes.gap * 2 : Math.min(body.implicitHeight + root.padding * 2, window.height - Styling.sizes.gap * 2)
                    color: Styling.colors.panelBackground
                    radius: Styling.radii.panel
                    border.width: Styling.controls.borderWidth
                    border.color: Styling.colors.borderSubtle
                    // Only the content takes focus. Two items that ask for it in the same
                    // panel would keep the arrow keys from the content.
                    Keys.onEscapePressed: Panels.close()

                    // Clicks on empty space in the panel must not close it
                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.AllButtons
                    }

                    Flickable {
                        anchors.fill: parent
                        anchors.margins: root.padding
                        contentHeight: body.implicitHeight
                        interactive: contentHeight > height
                        boundsBehavior: Flickable.StopAtBounds
                        clip: interactive

                        Loader {
                            id: body
                            focus: true
                            width: parent.width
                            height: root.fillHeight ? parent.parent.height : implicitHeight
                            sourceComponent: root.content
                        }
                    }
                }
            }
        }
    }
}
