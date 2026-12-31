pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

import qs.modules.state
import qs.services

Singleton {
    id: root

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool ready: !!sink && sink.ready && !!sink.audio
    readonly property real volume: ready ? sink.audio.volume : 0
    readonly property bool muted: ready && sink.audio.muted
    readonly property string sinkName: sink ? nameOf(sink) : ""

    readonly property var source: Pipewire.defaultAudioSource
    readonly property bool sourceReady: !!source && source.ready && !!source.audio
    readonly property real micVolume: sourceReady ? source.audio.volume : 0
    readonly property bool micMuted: sourceReady && source.audio.muted
    readonly property string sourceName: source ? nameOf(source) : ""

    readonly property var sinks: Pipewire.nodes.values.filter(n => n.audio && n.isSink && !n.isStream && !ours(n) && !hidden.includes(n.name))
    readonly property var sources: Pipewire.nodes.values.filter(n => n.audio && !n.isSink && !n.isStream && !hidden.includes(n.name))
    // For Settings, which must also list the hidden ones
    readonly property var devices: Pipewire.nodes.values.filter(n => n.audio && !n.isStream && !ours(n))
    readonly property var hidden: Array.from(Config.sound.hidden)
    readonly property real limit: Math.max(0.1, Math.min(1.5, Config.sound.limit / 100))
    // Apps playing sound
    readonly property var players: Pipewire.nodes.values.filter(n => n.audio && n.isStream && n.isSink && !ours(n))

    // Links from a real microphone to an app. Recording the speakers has a sink
    // as its source, so it does not count.
    readonly property var micLinks: Pipewire.linkGroups.values.filter(link =>
        link.source && link.target && !link.source.isSink && !link.source.isStream && link.target.isStream)
    readonly property var micApps: {
        const names = micLinks.map(link => appOf(link.target))
        return names.filter((name, index) => names.indexOf(name) === index)
    }

    // Parts of the sound preset, which nobody should have to choose or adjust
    function ours(node) {
        return node.name.startsWith("desktop_sound_preset")
    }

    function nameOf(node) {
        return node.nickname || node.description || node.name
    }

    function appOf(node) {
        const name = node.properties["application.name"] || nameOf(node)
        // Chromium-based apps such as Discord all report this name
        return name.startsWith("WEBRTC") ? node.properties["application.process.binary"] || name : name
    }

    function setVolume(node, value) {
        if (node && node.ready && node.audio) {
            node.audio.volume = Math.max(0, Math.min(limit, value))
        }
    }

    function changeVolume(amount) {
        if (ready) {
            sink.audio.volume = Math.max(0, Math.min(limit, Math.round((volume + amount) * 100) / 100))
        }
    }

    function toggleMute() {
        if (ready) {
            sink.audio.muted = !sink.audio.muted
        }
    }

    function toggleMicMute() {
        if (sourceReady) {
            source.audio.muted = !source.audio.muted
        }
    }

    // On to the next output. Settings > Sound can leave some out.
    function nextSink() {
        if (sinks.length < 2) {
            Panels.say("speaker", sinkName === "" ? "There is no sound output" : `${sinkName} is the only output`)
            return
        }
        const next = sinks[(sinks.indexOf(sink) + 1) % sinks.length]
        Pipewire.preferredDefaultAudioSink = next
        Panels.say(/head(set|phone)/i.test(nameOf(next) + next.name) ? "headphones" : "speaker", nameOf(next))
    }

    // Louder or quieter for the app in front only. Keys can repeat faster than the script
    // answers, so steps add up while it runs.
    property real pending: 0

    function nudgeApp(amount) {
        pending += amount
        if (!finder.running) {
            finder.running = true
        }
    }

    Process {
        id: finder
        command: [Quickshell.shellPath("scripts/app-sound.sh")].concat(root.players.map(n => `${n.id}:${n.properties["application.process.id"] || ""}`))
        stdout: StdioCollector {
            onStreamFinished: {
                const [windowClass, ...ids] = text.trim().split("\n")
                const amount = root.pending
                root.pending = 0
                if (windowClass === "") {
                    Panels.say("volume-x", "No app is in front")
                    return
                }
                // Some apps, such as those from Flatpak, don't say which process they are
                const plain = name => String(name || "").toLowerCase().replace(/[^a-z0-9]/g, "")
                const named = n => [n.properties["application.process.binary"], n.properties["application.name"]].map(plain)
                    .some(name => name.length > 2 && plain(windowClass).includes(name))
                let nodes = root.players.filter(n => ids.includes(String(n.id)))
                nodes = nodes.length > 0 ? nodes : root.players.filter(named)
                nodes = nodes.filter(n => n.ready && n.audio)
                const entry = Apps.ofWindow(windowClass)
                const name = entry ? entry.name : windowClass
                if (nodes.length === 0) {
                    Panels.say("volume-x", `${name} is not playing sound`)
                    return
                }
                const level = Math.max(0, Math.min(root.limit, Math.round((nodes[0].audio.volume + amount) * 20) / 20))
                nodes.forEach(n => n.audio.volume = level)
                Panels.say(level > 0 ? "volume-2" : "volume-x", `${name}  ${Math.round(level * 100)}%`)
            }
        }
    }

    // Quickshell only fills in audio and properties for tracked objects
    PwObjectTracker {
        objects: root.devices.concat(root.players, root.micLinks.map(link => link.target))
    }
}
