import QtQuick
import Quickshell

import qs.modules.theme
import qs.modules.ui
import qs.services

SettingsPage {
    id: root

    property string chosen: ""
    readonly property var monitor: Displays.monitors.find(m => m.name === chosen) || Displays.monitors[0] || null
    readonly property var draft: monitor ? Displays.draft[monitor.name] || null : null

    title: "Displays"
    description: "Drag the monitors to match your desk. Changes undo themselves after 15 seconds unless you keep them."

    Component.onCompleted: Displays.refresh()

    function sizeOf(name) {
        const d = Displays.draft[name]
        const size = d.mode.split("@")[0].split("x").map(Number)
        return { w: size[0] / d.scale, h: size[1] / d.scale }
    }

    // Moves next to the nearest edge of another monitor, so no gaps are left
    function snap(name, x, y) {
        const me = sizeOf(name)
        let best = null
        for (const other of Displays.monitors) {
            if (other.name === name) {
                continue
            }
            const o = Displays.draft[other.name]
            const s = sizeOf(other.name)
            const clampY = Math.abs(y - o.y) < 200 ? o.y : Math.max(o.y - me.h + 100, Math.min(o.y + s.h - 100, y))
            const clampX = Math.abs(x - o.x) < 200 ? o.x : Math.max(o.x - me.w + 100, Math.min(o.x + s.w - 100, x))
            for (const p of [[o.x + s.w, clampY], [o.x - me.w, clampY], [clampX, o.y + s.h], [clampX, o.y - me.h]]) {
                const far = Math.hypot(p[0] - x, p[1] - y)
                const overlaps = Displays.monitors.some(m => {
                    if (m.name === name) return false
                    const d = Displays.draft[m.name]
                    const t = sizeOf(m.name)
                    return p[0] < d.x + t.w && p[0] + me.w > d.x && p[1] < d.y + t.h && p[1] + me.h > d.y
                })
                if (!overlaps && (!best || far < best.far)) {
                    best = { far: far, x: Math.round(p[0]), y: Math.round(p[1]) }
                }
            }
        }
        if (best) {
            Displays.edit(name, "x", best.x)
            Displays.edit(name, "y", best.y)
        }
    }

    Rectangle {
        id: desk

        readonly property var names: Object.keys(Displays.draft)
        readonly property real minX: Math.min(...names.map(n => Displays.draft[n].x))
        readonly property real minY: Math.min(...names.map(n => Displays.draft[n].y))
        readonly property real maxX: Math.max(...names.map(n => Displays.draft[n].x + root.sizeOf(n).w))
        readonly property real maxY: Math.max(...names.map(n => Displays.draft[n].y + root.sizeOf(n).h))
        readonly property real ratio: names.length === 0 ? 1 : Math.min((width - 60) / (maxX - minX), (height - 40) / (maxY - minY))

        width: parent.width
        height: 190
        radius: Styling.radii.card
        color: Styling.colors.panelBackground

        Repeater {
            model: Displays.monitors

            Rectangle {
                id: box

                required property var modelData
                readonly property var place: Displays.draft[modelData.name]
                readonly property bool current: root.monitor === modelData

                width: root.sizeOf(modelData.name).w * desk.ratio - 4
                height: root.sizeOf(modelData.name).h * desk.ratio - 4
                radius: Styling.radii.small
                color: current ? Styling.colors.surfaceRaised : Styling.colors.surfaceCard
                border.width: current ? 2 : 1
                border.color: current ? Styling.colors.accent : Styling.colors.borderStrong
                z: drag.active ? 1 : 0

                Binding on x {
                    when: !drag.active
                    value: (desk.width - (desk.maxX - desk.minX) * desk.ratio) / 2 + (box.place.x - desk.minX) * desk.ratio + 2
                }
                Binding on y {
                    when: !drag.active
                    value: (desk.height - (desk.maxY - desk.minY) * desk.ratio) / 2 + (box.place.y - desk.minY) * desk.ratio + 2
                }

                Column {
                    anchors.centerIn: parent

                    StyledText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: box.modelData.name
                        font.bold: true
                    }

                    StyledText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        visible: Monitors.mainScreen && Monitors.mainScreen.name === box.modelData.name
                        text: "Main"
                        color: Styling.colors.textMuted
                    }
                }

                TapHandler {
                    onTapped: root.chosen = box.modelData.name
                }

                DragHandler {
                    id: drag
                    enabled: !Displays.trying
                    onActiveChanged: {
                        if (active) {
                            root.chosen = box.modelData.name
                        } else {
                            const offX = (desk.width - (desk.maxX - desk.minX) * desk.ratio) / 2 + 2
                            const offY = (desk.height - (desk.maxY - desk.minY) * desk.ratio) / 2 + 2
                            root.snap(box.modelData.name, (box.x - offX) / desk.ratio + desk.minX, (box.y - offY) / desk.ratio + desk.minY)
                        }
                    }
                }
            }
        }
    }

    Group {
        visible: root.draft !== null
        title: root.monitor ? `${root.monitor.name}, ${root.monitor.make} ${root.monitor.model}` : ""
        enabled: !Displays.trying

        ComboRow {
            readonly property var sizes: root.monitor ? Displays.modesOf(root.monitor).map(m => m.split("@")[0]) : []
            label: "Resolution"
            options: sizes.filter((s, i) => sizes.indexOf(s) === i).map(s => ({ label: s.replace("x", " × "), value: s }))
            value: root.draft ? root.draft.mode.split("@")[0] : ""
            onEdited: v => Displays.edit(root.monitor.name, "mode", Displays.modesOf(root.monitor).find(m => m.startsWith(v + "@")))
        }

        ComboRow {
            label: "Refresh rate"
            options: root.draft ? Displays.modesOf(root.monitor).filter(m => m.split("@")[0] === root.draft.mode.split("@")[0]).map(m => ({ label: m.split("@")[1] + " Hz", value: m })) : []
            value: root.draft ? root.draft.mode : ""
            onEdited: v => Displays.edit(root.monitor.name, "mode", v)
        }

        ComboRow {
            label: "Scale"
            options: [1, 1.25, 1.5, 2].map(s => ({ label: s * 100 + "%", value: s }))
            value: root.draft ? root.draft.scale : 1
            onEdited: v => Displays.edit(root.monitor.name, "scale", v)
        }

        ToggleRow {
            label: "Variable refresh rate"
            description: "Smoother games on monitors that support it"
            value: !!root.draft && root.draft.vrr
            onEdited: on => Displays.edit(root.monitor.name, "vrr", on)
        }

        SliderRow {
            visible: !!root.monitor && Brightness.has(root.monitor.name)
            label: "Brightness"
            from: 0
            to: 100
            step: 5
            value: root.monitor ? Brightness.of(root.monitor.name) : 0
            show: v => v + "%"
            onEdited: v => Brightness.set(root.monitor.name, v)
        }
    }

    Row {
        spacing: Styling.spacing.workspace

        Button {
            visible: !Displays.trying
            enabled: Displays.changed
            variant: "primary"
            text: "Try it"
            onClicked: Displays.attempt()
        }

        Button {
            visible: !Displays.trying && Displays.changed
            text: "Cancel"
            onClicked: Displays.draft = Displays.current()
        }

        Button {
            visible: Displays.trying
            variant: "primary"
            text: "Keep changes"
            onClicked: Displays.keep()
        }

        Button {
            visible: Displays.trying
            text: `Undo (${Displays.secondsLeft})`
            onClicked: Displays.undo()
        }
    }

    Group {
        ComboRow {
            label: "Main monitor"
            description: "Gets the full bar and the notifications"
            options: Quickshell.screens.map(s => ({ label: s.name, value: s.name }))
            value: Monitors.mainScreen ? Monitors.mainScreen.name : ""
            onEdited: v => Config.set("monitors", "main", v)
        }
    }
}
