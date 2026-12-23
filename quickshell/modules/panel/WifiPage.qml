import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Networking
import qs.config
import qs.config.components
import qs.services

ColumnLayout {
    id: root
    spacing: 12

    readonly property var wifiDevice: Net.wifiDevice
    readonly property var wiredDevice: Net.wiredDevice
    property var selectedNetwork: null
    property string errorMessage: ""
    property bool showPassword: false

    Component.onCompleted: if (wifiDevice && Networking.wifiEnabled) wifiDevice.scannerEnabled = true

    onSelectedNetworkChanged: {
        showPassword = false;
        if (selectedNetwork) Qt.callLater(() => psk.forceActiveFocus());
    }

    // Top Header: Wi-Fi Power Toggle
    PanelCard {
        Layout.fillWidth: true
        implicitHeight: 66

        RowLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 12

            Rectangle {
                width: 38; height: 38; radius: 19
                color: Net.wifiEnabled ? Colors.accentSurface : Colors.surfaceRaised
                border.width: 1
                border.color: Net.wifiEnabled ? Colors.accentOutline : Colors.outline
                Behavior on color { ColorAnimation { duration: Appearance.animFast } }

                Text {
                    anchors.centerIn: parent
                    text: Net.wifiEnabled ? "󰤨" : "󰤭"
                    color: Net.wifiEnabled ? Colors.accentColor : Colors.textMuted
                    font.family: Appearance.iconFont
                    font.pixelSize: Appearance.iconSizeLarge
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text {
                    text: "Wireless Network"
                    color: Colors.foregroundColor
                    font.family: Appearance.fontFamily
                    font.pixelSize: Appearance.fontSize
                    font.weight: Font.Bold
                }
                Text {
                    text: !root.wifiDevice
                        ? "No Wi-Fi interface detected"
                        : (Net.wifiEnabled ? (root.wifiDevice?.scannerEnabled ? "Scanning for networks…" : (Net.connectedWifi ? `Connected to ${Net.connectedWifi.name}` : "Wi-Fi enabled")) : "Wi-Fi turned off")
                    color: Colors.textMuted
                    font.family: Appearance.fontFamily
                    font.pixelSize: Appearance.fontSizeSmall
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
            }

            GlassSwitch {
                checked: Net.wifiEnabled
                onToggled: value => Networking.wifiEnabled = value
            }
        }
    }

    // Wired / Ethernet Card (if present)
    PanelCard {
        Layout.fillWidth: true
        visible: root.wiredDevice !== null
        implicitHeight: 58

        RowLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 10

            Rectangle {
                width: 34; height: 34; radius: 17
                color: Net.wiredConnected ? Colors.accentSurface : Colors.surfaceRaised
                Text {
                    anchors.centerIn: parent
                    text: "󰈀"
                    color: Net.wiredConnected ? Colors.success : Colors.textMuted
                    font.family: Appearance.iconFont
                    font.pixelSize: Appearance.iconSize
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1
                Text {
                    text: "Wired Connection"
                    color: Colors.foregroundColor
                    font.family: Appearance.fontFamily
                    font.pixelSize: Appearance.fontSize
                    font.weight: Font.DemiBold
                }
                Text {
                    text: Net.wiredConnected
                        ? `Connected · ${root.wiredDevice.linkSpeed ? root.wiredDevice.linkSpeed + " Mbps" : "Active link"}`
                        : "Cable unplugged"
                    color: Colors.textMuted
                    font.family: Appearance.fontFamily
                    font.pixelSize: Appearance.fontSizeSmall
                }
            }

            GlassButton {
                text: "Editor"
                icon: "󰒓"
                onClicked: Quickshell.execDetached(["nm-connection-editor"])
            }
        }
    }

    // Scan Bar
    RowLayout {
        Layout.fillWidth: true
        visible: !!root.wifiDevice && Net.wifiEnabled
        spacing: 8

        GlassButton {
            Layout.fillWidth: true
            icon: root.wifiDevice?.scannerEnabled ? "󰑐" : "󰤨"
            text: root.wifiDevice?.scannerEnabled ? "Scanning…" : "Scan Networks"
            accent: root.wifiDevice?.scannerEnabled ?? false
            onClicked: if (root.wifiDevice) root.wifiDevice.scannerEnabled = true
        }

        GlassButton {
            icon: "󰒓"
            text: "Advanced"
            onClicked: Quickshell.execDetached(["nm-connection-editor"])
        }
    }

    // Animated Password Card
    PanelCard {
        Layout.fillWidth: true
        visible: height > 2
        Layout.preferredHeight: root.selectedNetwork !== null ? pskCol.implicitHeight + 24 : 0
        clip: true
        highlighted: true
        color: Colors.surfaceRaised

        Behavior on Layout.preferredHeight {
            NumberAnimation { duration: Appearance.animNormal; easing.type: Appearance.easingEmphasized }
        }

        ColumnLayout {
            id: pskCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 12
            spacing: 8

            Text {
                text: `Connect to ${root.selectedNetwork?.name ?? "Network"}`
                color: Colors.foregroundColor
                font.family: Appearance.fontFamily
                font.pixelSize: Appearance.fontSize
                font.weight: Font.DemiBold
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                TextField {
                    id: psk
                    Layout.fillWidth: true
                    Layout.preferredHeight: Appearance.controlHeight
                    placeholderText: "Enter Wi-Fi password"
                    placeholderTextColor: Colors.textDim
                    echoMode: root.showPassword ? TextInput.Normal : TextInput.Password
                    color: Colors.foregroundColor
                    font.family: Appearance.fontFamily
                    font.pixelSize: Appearance.fontSizeSmall + 1
                    background: Rectangle {
                        radius: Appearance.radiusMedium
                        color: Colors.surfaceSubtle
                        border.width: 1
                        border.color: psk.activeFocus ? Colors.accentOutline : Colors.outline
                    }
                    onAccepted: connectBtn.clicked()
                    Keys.onEscapePressed: {
                        psk.text = "";
                        root.selectedNetwork = null;
                    }
                }

                GlassButton {
                    icon: root.showPassword ? "󰈉" : "󰈈"
                    onClicked: root.showPassword = !root.showPassword
                }

                GlassButton {
                    id: connectBtn
                    text: "Connect"
                    accent: true
                    onClicked: {
                        root.errorMessage = "";
                        if (root.selectedNetwork) {
                            root.selectedNetwork.connectWithPsk(psk.text);
                            psk.text = "";
                            root.selectedNetwork = null;
                        }
                    }
                }

                GlassButton {
                    text: "Cancel"
                    onClicked: {
                        psk.text = "";
                        root.selectedNetwork = null;
                    }
                }
            }
        }
    }

    // Error message banner
    PanelCard {
        Layout.fillWidth: true
        visible: root.errorMessage.length > 0
        implicitHeight: errText.implicitHeight + 16
        color: Colors.dangerSurface
        border.color: Colors.alpha(Colors.danger, 0.45)

        Text {
            id: errText
            anchors.fill: parent
            anchors.margins: 8
            text: `Connection error: ${root.errorMessage}`
            color: Colors.danger
            font.family: Appearance.fontFamily
            font.pixelSize: Appearance.fontSizeSmall
            wrapMode: Text.Wrap
        }
    }

    // Wi-Fi Network List
    ListView {
        id: wifiList
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: !!root.wifiDevice && Net.wifiEnabled && (root.wifiDevice.networks?.values?.length ?? 0) > 0
        clip: true
        spacing: 8
        model: visible ? root.wifiDevice.networks.values : []

        delegate: Rectangle {
            id: netCard
            required property var modelData
            width: wifiList.width
            implicitHeight: 58
            radius: Appearance.cardRadius
            color: modelData.connected
                ? Colors.accentSurface
                : (netHover.hovered ? Colors.surfaceHover : Colors.surfaceSubtle)
            border.width: 1
            border.color: modelData.connected
                ? Colors.accentOutline
                : (netHover.hovered ? Colors.outlineStrong : Colors.outline)

            Behavior on color { ColorAnimation { duration: Appearance.animFast } }
            Behavior on border.color { ColorAnimation { duration: Appearance.animFast } }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 12
                spacing: 12

                Text {
                    text: Net.wifiSignalIcon(netCard.modelData.signalStrength ?? 0)
                    color: netCard.modelData.connected ? Colors.accentColor : Colors.textMuted
                    font.family: Appearance.iconFont
                    font.pixelSize: Appearance.iconSizeLarge
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        text: netCard.modelData.name || "Hidden Network"
                        color: Colors.foregroundColor
                        font.family: Appearance.fontFamily
                        font.pixelSize: Appearance.fontSize
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }

                    Row {
                        spacing: 6
                        Text {
                            text: netCard.modelData.connected
                                ? "Connected"
                                : (netCard.modelData.known ? "Saved" : `${Math.round((netCard.modelData.signalStrength ?? 0) * 100)}% signal`)
                            color: netCard.modelData.connected ? Colors.accentColor : Colors.textMuted
                            font.family: Appearance.fontFamily
                            font.pixelSize: Appearance.fontSizeSmall
                        }
                        Text {
                            text: "•"
                            color: Colors.textDim
                            font.pixelSize: 10
                            visible: netCard.modelData.security !== WifiSecurityType.Open
                        }
                        Text {
                            text: WifiSecurityType.toString(netCard.modelData.security)
                            color: Colors.textDim
                            font.family: Appearance.fontFamily
                            font.pixelSize: Appearance.fontSizeSmall
                            visible: netCard.modelData.security !== WifiSecurityType.Open
                        }
                    }
                }

                GlassButton {
                    text: netCard.modelData.connected ? "Connected" : "Connect"
                    accent: netCard.modelData.connected
                    onClicked: {
                        if (netCard.modelData.connected) return;
                        root.errorMessage = "";
                        if (netCard.modelData.known || netCard.modelData.security === WifiSecurityType.Open || netCard.modelData.security === WifiSecurityType.Owe)
                            netCard.modelData.connect();
                        else
                            root.selectedNetwork = netCard.modelData;
                    }
                }
            }

            Connections {
                target: modelData
                function onConnectionFailed(reason) {
                    root.errorMessage = ConnectionFailReason.toString(reason);
                }
            }

            HoverHandler { id: netHover }
        }
    }

    // Empty state
    PanelCard {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: !root.wifiDevice || !Net.wifiEnabled || (root.wifiDevice.networks?.values?.length ?? 0) === 0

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
                    text: !Net.wifiEnabled ? "󰤭" : "󰤨"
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
                    text: !Net.wifiEnabled ? "Wi-Fi is Turned Off" : (!root.wifiDevice ? "No Wi-Fi Adapter" : "No Networks Found")
                    color: Colors.foregroundColor
                    font.family: Appearance.fontFamily
                    font.pixelSize: Appearance.fontSizeLarge
                    font.weight: Font.Bold
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: !Net.wifiEnabled
                        ? "Turn on Wi-Fi above to search for networks."
                        : "Click 'Scan Networks' or check your router."
                    color: Colors.textMuted
                    font.family: Appearance.fontFamily
                    font.pixelSize: Appearance.fontSizeSmall
                }
            }
        }
    }
}
