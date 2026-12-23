pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// One persistent controller caches all detected DDC displays and backlights.
Singleton {
    id: root

    property int percent: 0
    property var devices: []
    readonly property bool available: devices.length > 0
    property bool _ready: false
    property bool _inFlight: false
    property int _queuedPercent: -1
    property string _queuedDeviceId: ""

    readonly property string script: `${Quickshell.env("HOME")}/.config/quickshell/scripts/frankly_display_v0.3.py`
    readonly property string icon: percent <= 25 ? "󰃞" : percent <= 60 ? "󰃟" : "󰃠"
    signal brightnessChangedForOsd(int percent)

    IpcHandler {
        target: "brightness"
        function up(): void { root.setPercent(root.percent + 5); }
        function down(): void { root.setPercent(root.percent - 5); }
        function set(val: int): void { root.setPercent(val); }
        function refresh(): void { root.rescan(); }
    }

    function rescan() {
        if (daemon.running) daemon.write(JSON.stringify({ op: "rescan" }) + "\n");
    }

    function refresh() { rescan(); }
    function step(delta) { setPercent(root.percent + delta); }

    function setPercent(value) {
        if (!root.available) return;
        const next = Math.max(1, Math.min(100, Math.round(value)));
        root.percent = next;
        if (root._ready) root.brightnessChangedForOsd(next);
        root._queuedPercent = next;
        root._queuedDeviceId = "";
        requestTimer.restart();
    }

    function setDevice(deviceId, value) {
        const next = Math.max(1, Math.min(100, Math.round(value)));
        const copy = root.devices.map(device => {
            if (device.id !== deviceId) return device;
            const updated = {};
            for (const key in device) updated[key] = device[key];
            updated.percent = next;
            return updated;
        });
        root.devices = copy;
        root._queuedPercent = next;
        root._queuedDeviceId = deviceId;
        requestTimer.restart();
    }

    function sendQueued() {
        if (root._inFlight || root._queuedPercent < 0 || !daemon.running) return;
        const request = { op: root._queuedDeviceId ? "set-device" : "set-all",
                          percent: root._queuedPercent };
        if (root._queuedDeviceId) request.id = root._queuedDeviceId;
        root._queuedPercent = -1;
        root._queuedDeviceId = "";
        root._inFlight = true;
        daemon.write(JSON.stringify(request) + "\n");
    }

    Timer {
        id: requestTimer
        interval: 100
        repeat: false
        onTriggered: root.sendQueued()
    }

    Process {
        id: daemon
        command: ["python3", root.script, "serve"]
        running: true
        stdinEnabled: true
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: line => {
                try {
                    const result = JSON.parse(line);
                    if (result.type === "devices" || result.type === "done") {
                        const previousPercent = root.percent;
                        root.devices = result.devices ?? [];
                        root.percent = Number(result.percent ?? root.percent);
                        if (result.type === "devices" && root._ready
                                && !root._inFlight && root.percent !== previousPercent)
                            root.brightnessChangedForOsd(root.percent);
                    }
                    if (result.type === "done" || result.type === "error") {
                        root._inFlight = false;
                        if (root._queuedPercent >= 0) root.sendQueued();
                    }
                    root._ready = true;
                } catch (e) {}
            }
        }
        onExited: {
            root._inFlight = false;
            running = true;
        }
    }

    Connections {
        target: Quickshell
        function onScreensChanged() { root.rescan(); }
    }

    // Catch DRM connector changes that do not produce a new Wayland screen.
    Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: root.rescan()
    }
}
