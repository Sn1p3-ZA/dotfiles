import QtQuick

import qs.modules.theme
import qs.modules.ui
import qs.services

SettingsPage {
    title: "Drawing tablet"
    description: "Each tablet keeps its own settings"

    Group {
        visible: Tablets.connected.length === 0

        StyledText {
            width: parent.width
            wrapMode: Text.WordWrap
            text: "No drawing tablet is connected. Plug one in and it appears here.\n\nIf nothing happens, Linux may not know your tablet. OpenTabletDriver knows more of them. It is in the AUR, and replaces the drivers for all tablets."
            color: Styling.colors.textMuted
        }
    }

    Repeater {
        model: Tablets.connected

        Group {
            id: one

            required property var modelData
            readonly property string name: modelData.name
            readonly property var tablet: Tablets.of(name)

            title: Tablets.titleOf(name)

            ComboRow {
                label: "Draws on"
                controlWidth: 240
                options: Tablets.screens.map(s => s.name).concat(["current", ""]).map(o => ({ label: Tablets.outputName(o), value: o }))
                value: one.tablet.output
                onEdited: v => Tablets.set(one.name, { output: v })
            }

            ToggleRow {
                label: "Keep proportions"
                description: "A circle stays a circle. Leaves part of the tablet unused when its shape differs from the monitor's"
                value: one.tablet.keep
                onEdited: on => Tablets.set(one.name, { keep: on, area: null })
            }

            TabletArea {
                visible: one.tablet.width > 0 && !one.tablet.mouse
                name: one.name
            }

            SettingsRow {
                visible: !one.tablet.mouse
                label: "Used part of the tablet"
                description: "Drag it to move it, or its corner to change the size. A smaller part needs smaller movements"

                Button {
                    size: "sm"
                    variant: "ghost"
                    enabled: one.tablet.area !== null
                    text: "Use all of it"
                    onClicked: Tablets.set(one.name, { area: null })
                }
            }

            ToggleRow {
                label: "Left-handed"
                description: "For a tablet that is turned around, with its buttons on the right"
                value: one.tablet.leftHanded
                onEdited: on => Tablets.set(one.name, { leftHanded: on })
            }

            ToggleRow {
                label: "Move like a mouse"
                description: "The pointer moves from where it is, instead of jumping to the place of the pen"
                value: one.tablet.mouse
                onEdited: on => Tablets.set(one.name, { mouse: on })
            }
        }
    }

    Group {
        title: "Pen"

        SliderRow {
            label: "Ignore light touches"
            description: "How hard to press before it draws"
            from: 0
            to: 50
            step: 5
            value: Config.tablet.pressureFrom
            show: v => v + "%"
            onEdited: v => Config.set("tablet", "pressureFrom", v)
        }

        SliderRow {
            label: "Full pressure at"
            description: "Lower means less force for the thickest line"
            from: 60
            to: 100
            step: 5
            value: Config.tablet.pressureTo
            show: v => v + "%"
            onEdited: v => Config.set("tablet", "pressureTo", v)
        }

        ToggleRow {
            label: "Use the eraser button as an ordinary button"
            description: "For pens with a button that switches to the eraser"
            value: Config.tablet.eraserAsButton
            onEdited: on => Config.set("tablet", "eraserAsButton", on)
        }

        TabletTest {
            id: paper
        }

        Button {
            anchors.right: parent.right
            size: "sm"
            variant: "ghost"
            text: "Clear"
            onClicked: paper.clear()
        }
    }

    StyledText {
        width: parent ? parent.width : 0
        wrapMode: Text.WordWrap
        text: "The buttons on the tablet itself go to the drawing app, which decides what they do."
        color: Styling.colors.textMuted
    }
}
