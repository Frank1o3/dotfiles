import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.services

Text {
    id: root
    property bool compact: false
    color: connected ? Colors.color(5) : Colors.color(1)
    font.family: Appearance.fontFamily
    font.pixelSize: Appearance.fontSize
    font.weight: Font.Bold
    text: compact ? (connected ? (isWifi ? "󰖩" : "󰈀") : "󰖪") : (connected ? (isWifi ? "󰖩" : "󰈀") : "󰖪 Offline")

    property bool connected: false
    property bool isWifi: false

    Process {
        id: proc
        command: ["sh", "-c", "nmcli -t -f TYPE,STATE dev | grep -E ':connected$' | head -n1"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const line = this.text.trim();
                root.connected = line.length > 0;
                root.isWifi = line.startsWith("wifi");
            }
        }
    }

    Timer {
        interval: 10000
        running: true
        repeat: true
        onTriggered: if (!GameMode.active)
            proc.running = true
    }

    MouseArea {
        anchors.fill: parent
        anchors.topMargin: -10
        anchors.bottomMargin: -10
        onClicked: Qt.callLater(() => Quickshell.execDetached(["nm-connection-editor"]))
    }
}
