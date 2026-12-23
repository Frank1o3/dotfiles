import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower
import qs.config
import qs.config.components
import qs.modules.panel
import qs.services

// Uses the single shared SysMonitor singleton — no duplicate background polling.
ColumnLayout {
    id: root
    spacing: 12

    Component.onCompleted: SysMonitor.active = true
    Component.onDestruction: Qt.callLater(() => SysMonitor.active = AppWindowState.appCount("system") > 0)

    readonly property UPowerDevice bat: UPower.displayDevice

    RowLayout {
        Layout.fillWidth: true
        Text {
            text: GameMode.active
                ? "Game Mode active — hardware sampling paused to keep overhead zero."
                : "Telemetry is sampled only while this window is open."
            color: Colors.textMuted
            font.family: Appearance.fontFamily
            font.pixelSize: Appearance.fontSizeSmall
            Layout.fillWidth: true
        }

        Text {
            text: GameMode.active ? "PAUSED" : "4s LIVE"
            color: GameMode.active ? Colors.warning : Colors.accentColor
            font.family: Appearance.monoFont
            font.pixelSize: 10
            font.weight: Font.Bold
        }
    }

    GridLayout {
        Layout.fillWidth: true
        columns: 2
        rowSpacing: 10
        columnSpacing: 10

        GaugeCard {
            Layout.fillWidth: true
            Layout.preferredHeight: 126
            icon: "󰍛"
            label: "CPU Usage"
            value: SysMonitor.cpuUsage
            unit: "%"
            accent: SysMonitor.cpuUsage > 85 ? Colors.danger : Colors.accentColor
        }

        GaugeCard {
            Layout.fillWidth: true
            Layout.preferredHeight: 126
            icon: "󰘚"
            label: SysMonitor.memoryUsed ? `Memory (${SysMonitor.memoryUsed} / ${SysMonitor.memoryTotal})` : "Memory"
            value: SysMonitor.memoryUsage
            unit: "%"
            accent: SysMonitor.memoryUsage > 85 ? Colors.danger : Colors.info
        }

        GaugeCard {
            Layout.fillWidth: true
            Layout.preferredHeight: 126
            icon: "󰢮"
            label: "Integrated GPU"
            value: SysMonitor.igpuUsage
            unit: "%"
            accent: Colors.success
        }

        GaugeCard {
            Layout.fillWidth: true
            Layout.preferredHeight: 126
            icon: "󰔄"
            label: "CPU Temperature"
            value: SysMonitor.temperature
            unit: "°C"
            maximum: 100
            accent: SysMonitor.temperature >= 85 ? Colors.danger : Colors.warning
        }

        GaugeCard {
            Layout.fillWidth: true
            Layout.preferredHeight: 126
            icon: "󰋊"
            label: "Root Storage (/)"
            value: SysMonitor.diskUsage
            unit: "% used"
            accent: SysMonitor.diskUsage >= 90 ? Colors.danger : Colors.accentColor
        }

        // Power / Battery Card
        PanelCard {
            Layout.fillWidth: true
            Layout.preferredHeight: 126

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 6

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    width: 38
                    height: 38
                    radius: 12
                    color: Colors.accentSurface
                    Text {
                        anchors.centerIn: parent
                        text: root.bat?.isLaptopBattery
                            ? (root.bat.state === UPowerDeviceState.Charging ? "󰂄" : "󰁹")
                            : (GameMode.active ? "󰊴" : "󰓅")
                        color: GameMode.active ? Colors.warning : Colors.accentColor
                        font.family: Appearance.iconFont
                        font.pixelSize: 20
                    }
                }

                Text {
                    text: root.bat?.isLaptopBattery
                        ? `${Math.round(root.bat.percentage * 100)}% · ${root.bat.state === UPowerDeviceState.Charging ? "Charging" : "Discharging"}`
                        : (GameMode.active ? "Performance Mode" : "Balanced Profile")
                    color: Colors.foregroundColor
                    font.family: Appearance.fontFamily
                    font.pixelSize: Appearance.fontSize
                    font.weight: Font.Bold
                    Layout.alignment: Qt.AlignHCenter
                }

                Text {
                    text: root.bat?.isLaptopBattery
                        ? (root.bat.changeRate > 0 ? `${root.bat.changeRate.toFixed(1)} W rate` : "Battery healthy")
                        : (GameMode.active ? "Shell motion & blur paused" : "Adaptive power management")
                    color: Colors.textMuted
                    font.family: Appearance.fontFamily
                    font.pixelSize: Appearance.fontSizeSmall
                    Layout.alignment: Qt.AlignHCenter
                }
            }
        }
    }

    Item { Layout.fillHeight: true }
}
