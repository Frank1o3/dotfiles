import QtQuick
import QtQuick.Layouts
import qs.config
import qs.config.components
import qs.services

ColumnLayout {
    id: root

    property string screenName: ""
    signal dismissRequested()

    spacing: 8
    implicitWidth: 332
    implicitHeight: 382

    RowLayout {
        Layout.fillWidth: true
        Layout.preferredHeight: 42
        spacing: 10

        Rectangle {
            Layout.preferredWidth: 38
            Layout.preferredHeight: 38
            radius: Appearance.radiusLarge
            color: Colors.accentSurface
            border.width: 1
            border.color: Colors.accentOutline

            Text {
                anchors.centerIn: parent
                text: "󰍜"
                color: Colors.accentColor
                font.family: Appearance.iconFont
                font.pixelSize: 19
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1

            Text {
                text: "Quick Controls"
                color: Colors.foregroundColor
                font.family: Appearance.fontFamily
                font.pixelSize: Appearance.fontSizeLarge
                font.weight: Font.Bold
            }

            Text {
                Layout.fillWidth: true
                text: `${Net.wifiConnected ? (Net.connectedWifi?.name ?? "Wi-Fi connected") : (Net.wifiEnabled ? "Wi-Fi on" : "Wi-Fi off")} · Bluetooth ${Net.btEnabled ? "on" : "off"}`
                color: Colors.textMuted
                font.family: Appearance.fontFamily
                font.pixelSize: Appearance.fontSizeSmall
                elide: Text.ElideRight
            }
        }

        GlassButton {
            text: ""
            icon: "󰅖"
            onClicked: root.dismissRequested()
        }
    }

    GridLayout {
        Layout.fillWidth: true
        columns: 2
        columnSpacing: 8
        rowSpacing: 8

        QuickToggle {
            Layout.fillWidth: true
            icon: Net.wifiEnabled ? (Net.wifiConnected ? Net.icon : "󰤯") : "󰤭"
            label: "Wi-Fi"
            subLabel: Net.wifiConnected ? (Net.connectedWifi?.name ?? "Connected") : (Net.wifiEnabled ? "Enabled" : "Off")
            active: Net.wifiEnabled
            hasDetails: true
            onClicked: Net.toggleWifi()
            onDetailsClicked: AppWindowState.open("wifi", root.screenName)
        }

        QuickToggle {
            Layout.fillWidth: true
            icon: "󰂯"
            label: "Bluetooth"
            subLabel: Net.btAvailable ? `${Net.btConnectedCount} connected` : "Unavailable"
            active: Net.btEnabled
            hasDetails: Net.btAvailable
            onClicked: Net.toggleBluetooth()
            onDetailsClicked: AppWindowState.open("bluetooth", root.screenName)
        }

        QuickToggle {
            Layout.fillWidth: true
            icon: Notifications.dnd ? "󰂛" : "󰂚"
            label: "Do Not Disturb"
            subLabel: Notifications.dnd ? "Alerts muted" : "Alerts on"
            active: Notifications.dnd
            hasDetails: true
            onClicked: Notifications.toggleDnd()
            onDetailsClicked: PanelState.openToPage(root.screenName, "notifications")
        }

        QuickToggle {
            Layout.fillWidth: true
            icon: Caffeine.active ? "󰅶" : "󰾪"
            label: "Caffeine"
            subLabel: Caffeine.active ? "Screen awake" : "Normal sleep"
            active: Caffeine.active
            onClicked: Caffeine.toggle()
        }

        QuickToggle {
            Layout.fillWidth: true
            Layout.columnSpan: 2
            icon: "󰊴"
            label: "Game Mode"
            subLabel: GameMode.manualOverride
                ? (GameMode.active ? "Manual · On" : "Manual · Off")
                : (GameMode.active ? "Performance mode" : "Automatic")
            active: GameMode.active
            onClicked: GameMode.toggleManual()
        }
    }

    RowLayout {
        Layout.fillWidth: true

        Text {
            Layout.fillWidth: true
            text: "Brightness"
            color: Colors.foregroundColor
            font.family: Appearance.fontFamily
            font.pixelSize: Appearance.fontSizeSmall + 1
            font.weight: Font.DemiBold
        }

        Text {
            text: Brightness.available ? `${Brightness.percent}%` : "Unavailable"
            color: Colors.textMuted
            font.family: Appearance.monoFont
            font.pixelSize: Appearance.fontSizeXSmall
        }
    }

    GlassSlider {
        Layout.fillWidth: true
        icon: Brightness.icon
        from: 1
        to: 100
        stepSize: 1
        value: Brightness.percent
        enabled: Brightness.available
        onMoved: value => Brightness.setPercent(value)
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        GlassButton {
            Layout.fillWidth: true
            text: "Displays"
            icon: "󰍹"
            onClicked: AppWindowState.open("displays", root.screenName)
        }

        GlassButton {
            Layout.fillWidth: true
            text: "Settings"
            icon: "󰒓"
            onClicked: AppWindowState.open("settings", root.screenName)
        }
    }
}
