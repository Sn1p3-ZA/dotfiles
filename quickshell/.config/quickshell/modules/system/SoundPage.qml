import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

import qs.modules.state
import qs.modules.theme
import qs.modules.ui
import qs.services

Column {
    id: root

    spacing: Styling.spacing.panel

    PageHeader {
        title: "Sound"
        settingsPage: "sound"
    }

    component Devices: Column {
        id: devices

        property string title: ""
        property var nodes: []
        property var current: null

        signal chosen(var node)

        width: root.width
        spacing: 2

        StyledText {
            text: devices.title
            color: Styling.colors.textMuted
        }

        Repeater {
            model: devices.nodes

            ChoiceRow {
                required property var modelData
                text: Audio.nameOf(modelData)
                chosen: modelData === devices.current
                onClicked: devices.chosen(modelData)
            }
        }
    }

    Devices {
        title: "Play through"
        nodes: Audio.sinks
        current: Audio.sink
        onChosen: node => Pipewire.preferredDefaultAudioSink = node
    }

    VolumeRow {
        node: Audio.sink
    }

    StyledText {
        text: "Preset"
        color: Styling.colors.textMuted
    }

    SegmentedControl {
        width: parent.width
        model: SoundPreset.all.map(p => p.name)
        Binding on currentIndex {
            value: SoundPreset.all.findIndex(p => p.key === SoundPreset.current)
        }
        onActivated: index => SoundPreset.choose(SoundPreset.all[index].key)
    }

    Devices {
        title: "Listen with"
        nodes: Audio.sources
        current: Audio.source
        onChosen: node => Pipewire.preferredDefaultAudioSource = node
    }

    VolumeRow {
        node: Audio.source
        iconName: "mic"
        mutedIconName: "mic-off"
    }

    StyledText {
        visible: Audio.players.length > 0
        text: "Apps"
        color: Styling.colors.textMuted
    }

    Repeater {
        model: Audio.players

        Column {
            id: app

            required property var modelData

            width: root.width

            StyledText {
                width: parent.width
                leftPadding: Styling.spacing.section
                text: Audio.appOf(app.modelData)
                elide: Text.ElideRight
            }

            VolumeRow {
                node: app.modelData
            }
        }
    }

    Button {
        width: parent.width
        text: "Open mixer"
        onClicked: {
            Quickshell.execDetached(["pavucontrol"])
            Panels.close()
        }
    }
}
