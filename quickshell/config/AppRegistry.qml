pragma Singleton
import Quickshell

Singleton {
    readonly property var applications: [
        {
            key: "displays",
            name: "Displays",
            title: "Veyra Displays",
            subtitle: "Brightness and display controls",
            keywords: "monitor screen brightness layout",
            icon: "󰍹",
            width: 680,
            height: 390
        },
        {
            key: "wifi",
            name: "Wi-Fi",
            title: "Veyra Wi-Fi",
            subtitle: "Wireless networks and connection status",
            keywords: "network internet wireless",
            icon: "󰖩",
            width: 690,
            height: 450,
            expandedHeight: 540,
            centered: true
        },
        {
            key: "bluetooth",
            name: "Bluetooth",
            title: "Veyra Bluetooth",
            subtitle: "Bluetooth adapter, devices, and pairing",
            keywords: "devices pairing",
            icon: "󰂯",
            width: 690,
            height: 450
        },
        {
            key: "system",
            name: "System Monitor",
            title: "Veyra System Monitor",
            subtitle: "Live hardware and system statistics",
            keywords: "cpu ram memory telemetry",
            icon: "󰍛",
            width: 720,
            height: 520
        },
        {
            key: "settings",
            name: "Settings",
            title: "Veyra Settings",
            subtitle: "Shell behavior, desktop controls, and shortcuts",
            keywords: "preferences config",
            icon: "󰒓",
            width: 720,
            height: 460
        }
    ]

    function get(appName) {
        return applications.find(app => app.key === appName) ?? null;
    }
}
