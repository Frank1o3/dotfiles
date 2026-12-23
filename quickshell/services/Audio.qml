pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

// Single source of truth for PipeWire audio state across bar, panel, and OSD.
Singleton {
    id: root

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource

    readonly property var sinks: (Pipewire.nodes?.values ?? []).filter(n => n.isSink && !n.isStream)
    readonly property var sources: (Pipewire.nodes?.values ?? []).filter(n => !n.isSink && !n.isStream && n.audio)
    readonly property var streams: (Pipewire.nodes?.values ?? []).filter(n => n.isStream && n.audio)

    readonly property bool hasSink: !!sink?.audio
    readonly property bool hasSource: !!source?.audio

    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? false
    readonly property int volumePercent: Math.round(volume * 100)

    readonly property real sourceVolume: source?.audio?.volume ?? 0
    readonly property bool sourceMuted: source?.audio?.muted ?? false
    readonly property int sourceVolumePercent: Math.round(sourceVolume * 100)

    readonly property string volumeIcon: {
        if (muted || volume <= 0.001) return "󰝟";
        if (volume < 0.34) return "󰕿";
        if (volume < 0.67) return "󰖀";
        return "󰕾";
    }

    readonly property string micIcon: sourceMuted ? "󰍭" : "󰍬"

    property bool _ready: false
    property real _lastVolume: -1
    property bool _lastMuted: false
    property bool _lastSourceMuted: false

    signal sinkChangedForOsd(real volume, bool muted)
    signal sourceMutedChangedForOsd(bool muted)

    function trackedNodes() {
        const objects = [];
        if (root.sink) objects.push(root.sink);
        if (root.source) objects.push(root.source);
        for (const node of root.sinks) objects.push(node);
        for (const node of root.sources) objects.push(node);
        for (const node of root.streams) objects.push(node);
        return objects;
    }

    PwObjectTracker {
        objects: root.trackedNodes()
    }

    Timer {
        interval: 600
        running: true
        repeat: false
        onTriggered: {
            root._lastVolume = root.volume;
            root._lastMuted = root.muted;
            root._lastSourceMuted = root.sourceMuted;
            root._ready = true;
        }
    }

    onVolumeChanged: {
        if (!root._ready) return;
        if (Math.abs(root.volume - root._lastVolume) > 0.004) {
            root._lastVolume = root.volume;
            root.sinkChangedForOsd(root.volume, root.muted);
        }
    }

    onMutedChanged: {
        if (!root._ready) return;
        if (root.muted !== root._lastMuted) {
            root._lastMuted = root.muted;
            root.sinkChangedForOsd(root.volume, root.muted);
        }
    }

    onSourceMutedChanged: {
        if (!root._ready) return;
        if (root.sourceMuted !== root._lastSourceMuted) {
            root._lastSourceMuted = root.sourceMuted;
            root.sourceMutedChangedForOsd(root.sourceMuted);
        }
    }

    function setVolume(val) {
        if (!root.sink?.audio) return;
        root.sink.audio.volume = Math.max(0, Math.min(1, val));
    }

    function stepVolume(delta) {
        if (!root.sink?.audio) return;
        setVolume(root.sink.audio.volume + delta);
    }

    function toggleMute() {
        if (!root.sink?.audio) return;
        root.sink.audio.muted = !root.sink.audio.muted;
    }

    function setSourceVolume(val) {
        if (!root.source?.audio) return;
        root.source.audio.volume = Math.max(0, Math.min(1, val));
    }

    function toggleSourceMute() {
        if (!root.source?.audio) return;
        root.source.audio.muted = !root.source.audio.muted;
    }

    function setDefaultSink(node) {
        if (node) Pipewire.preferredDefaultAudioSink = node;
    }

    function setDefaultSource(node) {
        if (node) Pipewire.preferredDefaultAudioSource = node;
    }
}
