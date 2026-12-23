pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Single source of truth for display brightness across bar, control center, and OSD.
// Chains set -> read cleanly to avoid race conditions from concurrent brightnessctl calls.
Singleton {
    id: root

    property bool available: false
    property int percent: 0
    property int _pendingPercent: -1
    property bool _ready: false

    readonly property string icon: {
        if (percent <= 25) return "󰃞";
        if (percent <= 60) return "󰃟";
        return "󰃠";
    }

    signal brightnessChangedForOsd(int percent)

    IpcHandler {
        target: "brightness"
        function up(): void { root.step(5); }
        function down(): void { root.step(-5); }
        function set(val: int): void { root.setPercent(val); }
        function refresh(): void { root.refresh(); }
    }

    function refresh() {
        if (!getProc.running) getProc.running = true;
    }

    function setPercent(val) {
        const clamped = Math.max(1, Math.min(100, Math.round(val)));
        root.percent = clamped;
        if (root._ready) root.brightnessChangedForOsd(clamped);

        if (setProc.running) {
            root._pendingPercent = clamped;
            return;
        }
        setProc.targetValue = clamped;
        setProc.running = true;
    }

    function step(delta) {
        setPercent(root.percent + delta);
    }

    Process {
        id: getProc
        command: ["brightnessctl", "-m"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const match = this.text.match(/^[^,\n]+,backlight,[^,\n]*,(\d+)%/m);
                root.available = !!match;
                if (match && !setProc.running && root._pendingPercent < 0) {
                    const nextVal = Number(match[1]);
                    if (root._ready && nextVal !== root.percent) {
                        root.percent = nextVal;
                        root.brightnessChangedForOsd(nextVal);
                    } else {
                        root.percent = nextVal;
                    }
                }
                root._ready = true;
            }
        }
    }

    Process {
        id: setProc
        property int targetValue: 50
        command: ["brightnessctl", "set", `${targetValue}%`]
        onExited: {
            if (root._pendingPercent >= 0) {
                const next = root._pendingPercent;
                root._pendingPercent = -1;
                setProc.targetValue = next;
                setProc.running = true;
            }
        }
    }

    // Light passive sync so external brightnessctl keybinds update bar & OSD.
    Timer {
        interval: 10000
        running: !GameMode.active && root.available
        repeat: true
        onTriggered: root.refresh()
    }
}
