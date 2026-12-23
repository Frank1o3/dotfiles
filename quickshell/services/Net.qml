pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Networking
import Quickshell.Bluetooth

// Unified native Networking + Bluetooth state singleton.
// Replaces periodic `nmcli` shell polling with live Quickshell bindings.
Singleton {
    id: root

    readonly property var wifiDevice: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wiredDevice: Networking.devices.values.find(d => d.type === DeviceType.Wired) ?? null
    readonly property var connectedWifi: wifiDevice?.networks?.values?.find(n => n.connected) ?? null

    readonly property bool wifiEnabled: Networking.wifiEnabled
    readonly property bool wifiConnected: !!connectedWifi
    readonly property bool wiredConnected: !!(wiredDevice?.hasLink)
    readonly property bool connected: wiredConnected || wifiConnected
    readonly property bool isWifi: !wiredConnected && wifiConnected

    readonly property string statusText: {
        if (wiredConnected) return "Ethernet";
        if (wifiConnected) return connectedWifi.name || "Wi-Fi";
        if (wifiEnabled) return "Disconnected";
        return "Wi-Fi Off";
    }

    readonly property string icon: {
        if (wiredConnected) return "󰈀";
        if (wifiConnected) return wifiSignalIcon(connectedWifi.signalStrength ?? 1);
        if (wifiEnabled) return "󰤯";
        return "󰤭";
    }

    function wifiSignalIcon(strength) {
        if (strength > 0.72) return "󰤨";
        if (strength > 0.48) return "󰤥";
        if (strength > 0.25) return "󰤢";
        return "󰤟";
    }

    function toggleWifi() {
        Networking.wifiEnabled = !Networking.wifiEnabled;
    }

    // Bluetooth convenience getters
    readonly property BluetoothAdapter btAdapter: Bluetooth.defaultAdapter
    readonly property bool btAvailable: !!btAdapter
    readonly property bool btEnabled: btAdapter?.enabled ?? false
    readonly property var btDevices: btAdapter?.devices?.values ?? []
    readonly property int btConnectedCount: btDevices.filter(d => d.connected).length

    function toggleBluetooth() {
        if (btAdapter) btAdapter.enabled = !btAdapter.enabled;
    }
}
