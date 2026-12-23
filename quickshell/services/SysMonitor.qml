pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// Single hardware telemetry service. Runs only while the Control Center is open
// and outside Game Mode, replacing duplicate polling across pages.
Singleton {
    id: root

    property int cpuUsage: 0
    property int igpuUsage: -1
    property int memoryUsage: 0
    property string memoryUsed: ""
    property string memoryTotal: ""
    property int diskUsage: 0
    property int temperature: -1
    property bool active: false

    Process {
        id: proc
        command: [`${Quickshell.env("HOME")}/.config/quickshell/scripts/sysmon.sh`]
        running: root.active && !GameMode.active

        stdout: SplitParser {
            splitMarker: "\n"
            onRead: line => {
                try {
                    const data = JSON.parse(line);
                    root.cpuUsage = data.cpu ?? 0;
                    root.igpuUsage = data.igpu ?? -1;
                    root.memoryUsage = data.memory ?? 0;
                    root.memoryUsed = data.memUsed ?? "";
                    root.memoryTotal = data.memTotal ?? "";
                    root.diskUsage = data.disk ?? 0;
                    root.temperature = data.temp ?? -1;
                } catch (e) {}
            }
        }
    }
}
