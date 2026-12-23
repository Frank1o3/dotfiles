import QtQuick
import QtQuick.Layouts
import qs.config
import qs.config.components
import qs.services

ColumnLayout {
    id: root
    spacing: 12

    readonly property var adapter: Net.btAdapter
    readonly property var devices: Net.btDevices

    function getDeviceIcon(iconName, deviceName) {
        const name = (iconName || deviceName || "").toLowerCase();
        if (name.includes("head") || name.includes("audio") || name.includes("ear") || name.includes("sound")) return "󰋋";
        if (name.includes("keyboard")) return "󰌌";
        if (name.includes("mouse") || name.includes("trackball")) return "󰍽";
        if (name.includes("game") || name.includes("controller") || name.includes("pad")) return "󰊴";
        if (name.includes("phone")) return "󰏲";
        if (name.includes("watch")) return "󰂚";
        return "󰂯";
    }

    // Header & Adapter Toggle
    PanelCard {
        Layout.fillWidth: true
        implicitHeight: 66

        RowLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 12

            Rectangle {
                width: 38; height: 38; radius: 19
                color: Net.btEnabled ? Colors.accentSurface : Colors.surfaceRaised
                border.width: 1
                border.color: Net.btEnabled ? Colors.accentOutline : Colors.outline
                Behavior on color { ColorAnimation { duration: Appearance.animFast } }

                Text {
                    anchors.centerIn: parent
                    text: Net.btEnabled ? "󰂯" : "󰂲"
                    color: Net.btEnabled ? Colors.accentColor : Colors.textMuted
                    font.family: Appearance.iconFont
                    font.pixelSize: Appearance.iconSizeLarge
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text {
                    text: root.adapter?.name ?? "Bluetooth"
                    color: Colors.foregroundColor
                    font.family: Appearance.fontFamily
                    font.pixelSize: Appearance.fontSize
                    font.weight: Font.Bold
                }
                Text {
                    text: !root.adapter
                        ? "No Bluetooth adapter found"
                        : (root.adapter.enabled ? (root.adapter.discovering ? "Scanning for nearby devices…" : "Ready & active") : "Turned off")
                    color: Colors.textMuted
                    font.family: Appearance.fontFamily
                    font.pixelSize: Appearance.fontSizeSmall
                }
            }

            GlassSwitch {
                checked: Net.btEnabled
                enabled: Net.btAvailable
                onToggled: value => { if (root.adapter) root.adapter.enabled = value }
            }
        }
    }

    // Action Controls
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        visible: Net.btAvailable && Net.btEnabled

        GlassButton {
            Layout.fillWidth: true
            icon: root.adapter?.discovering ? "󰑐" : "󰐥"
            text: root.adapter?.discovering ? "Stop Scan" : "Scan Devices"
            accent: root.adapter?.discovering ?? false
            onClicked: if (root.adapter) root.adapter.discovering = !root.adapter.discovering
        }

        GlassButton {
            Layout.fillWidth: true
            icon: (root.adapter?.discoverable ?? false) ? "󰘵" : "󰍹"
            text: (root.adapter?.discoverable ?? false) ? "Discoverable" : "Make Discoverable"
            accent: root.adapter?.discoverable ?? false
            onClicked: if (root.adapter) {
                root.adapter.discoverableTimeout = 120;
                root.adapter.discoverable = !root.adapter.discoverable;
            }
        }

        GlassButton {
            Layout.fillWidth: true
            icon: (root.adapter?.pairable ?? false) ? "󰌹" : "󰌸"
            text: (root.adapter?.pairable ?? false) ? "Pairing On" : "Enable Pairing"
            accent: root.adapter?.pairable ?? false
            onClicked: if (root.adapter) {
                root.adapter.pairableTimeout = 120;
                root.adapter.pairable = !root.adapter.pairable;
            }
        }
    }

    // Device List
    ListView {
        id: devList
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: Net.btAvailable && Net.btEnabled && root.devices.length > 0
        clip: true
        spacing: 8
        model: visible ? root.devices : []

        delegate: Rectangle {
            id: devCard
            required property var modelData
            width: devList.width
            implicitHeight: 62
            radius: Appearance.cardRadius
            color: modelData.connected
                ? Colors.accentSurface
                : (devHover.hovered ? Colors.surfaceHover : Colors.surfaceSubtle)
            border.width: 1
            border.color: modelData.connected
                ? Colors.accentOutline
                : (devHover.hovered ? Colors.outlineStrong : Colors.outline)

            Behavior on color { ColorAnimation { duration: Appearance.animFast } }
            Behavior on border.color { ColorAnimation { duration: Appearance.animFast } }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 12
                spacing: 12

                Rectangle {
                    width: 36; height: 36; radius: Appearance.radius
                    color: devCard.modelData.connected ? Colors.alpha(Colors.accentColor, 0.22) : Colors.surfaceRaised

                    Text {
                        anchors.centerIn: parent
                        text: root.getDeviceIcon(devCard.modelData.icon, devCard.modelData.name)
                        color: devCard.modelData.connected ? Colors.accentColor : Colors.foregroundColor
                        font.family: Appearance.iconFont
                        font.pixelSize: Appearance.iconSize + 1
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Text {
                            text: devCard.modelData.name || devCard.modelData.address || "Bluetooth Device"
                            color: Colors.foregroundColor
                            font.family: Appearance.fontFamily
                            font.pixelSize: Appearance.fontSize
                            font.weight: Font.DemiBold
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                        }

                        Row {
                            visible: devCard.modelData.batteryAvailable
                            spacing: 3
                            Text {
                                text: "󰂀"
                                color: Colors.success
                                font.family: Appearance.iconFont
                                font.pixelSize: 12
                            }
                            Text {
                                text: `${Math.round((devCard.modelData.battery ?? 0) * 100)}%`
                                color: Colors.textMuted
                                font.family: Appearance.monoFont
                                font.pixelSize: Appearance.fontSizeXSmall
                                font.weight: Font.Bold
                            }
                        }
                    }

                    Text {
                        text: devCard.modelData.connected
                            ? "Connected"
                            : (devCard.modelData.paired ? "Paired" : (devCard.modelData.pairing ? "Pairing…" : "Available"))
                        color: devCard.modelData.connected ? Colors.accentColor : Colors.textMuted
                        font.family: Appearance.fontFamily
                        font.pixelSize: Appearance.fontSizeSmall
                    }
                }

                GlassButton {
                    text: devCard.modelData.pairing
                        ? "Pairing…"
                        : (devCard.modelData.connected ? "Disconnect" : (devCard.modelData.paired ? "Connect" : "Pair"))
                    accent: devCard.modelData.connected
                    enabled: !devCard.modelData.pairing
                    onClicked: {
                        if (devCard.modelData.connected) devCard.modelData.disconnect();
                        else if (devCard.modelData.paired) devCard.modelData.connect();
                        else devCard.modelData.pair();
                    }
                }

                Rectangle {
                    visible: devCard.modelData.paired
                    width: 30; height: 30; radius: 15
                    color: "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: "󰆴"
                        color: forgetState.hovered ? Colors.danger : Colors.textMuted
                        font.family: Appearance.iconFont
                        font.pixelSize: Appearance.iconSizeSmall + 1
                    }

                    StateLayer {
                        id: forgetState
                        anchors.fill: parent
                        radius: 15
                        stateColor: Colors.danger
                        onClicked: devCard.modelData.forget()
                    }
                }
            }

            HoverHandler { id: devHover }
        }
    }

    // Empty / Off State
    PanelCard {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: !Net.btAvailable || !Net.btEnabled || root.devices.length === 0

        ColumnLayout {
            anchors.centerIn: parent
            spacing: 12

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                width: 60; height: 60; radius: 30
                color: Colors.accentSurface
                border.width: 1
                border.color: Colors.accentOutline
                Text {
                    anchors.centerIn: parent
                    text: !Net.btAvailable || !Net.btEnabled ? "󰂲" : "󰂯"
                    color: Colors.accentColor
                    font.family: Appearance.iconFont
                    font.pixelSize: 26
                }
            }

            ColumnLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 4
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: !Net.btAvailable
                        ? "Bluetooth Unavailable"
                        : (!Net.btEnabled ? "Bluetooth is Off" : "No Devices Found")
                    color: Colors.foregroundColor
                    font.family: Appearance.fontFamily
                    font.pixelSize: Appearance.fontSizeLarge
                    font.weight: Font.Bold
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: !Net.btAvailable
                        ? "Check that the BlueZ service is running."
                        : (!Net.btEnabled ? "Turn Bluetooth on to connect devices." : "Click 'Scan Devices' to discover nearby devices.")
                    color: Colors.textMuted
                    font.family: Appearance.fontFamily
                    font.pixelSize: Appearance.fontSizeSmall
                }
            }
        }
    }
}
