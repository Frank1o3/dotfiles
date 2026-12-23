import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.config.components
import qs.modules.panel
import qs.services

RowLayout {
    id: root

    spacing: 16
    implicitWidth: 880
    implicitHeight: 530

    property bool panelOpen: false
    property string page: PanelState.targetPage || "home"

    SystemClock {
        id: sysClock
        precision: SystemClock.Minutes
        enabled: root.panelOpen
    }

    Connections {
        target: PanelState
        function onTargetPageChanged() {
            if (PanelState.targetPage && root.page !== PanelState.targetPage)
                root.page = PanelState.targetPage;
        }
    }

    onPageChanged: PanelState.targetPage = root.page

    onPanelOpenChanged: {
        SysMonitor.active = PanelState.anyOpen;
        if (!PanelState.anyOpen) {
            PanelState.targetPage = "home";
        } else if (panelOpen) {
            Brightness.refresh();
        }
    }

    readonly property int pageIndex: Math.max(0, destinations.findIndex(d => d.key === root.page))

    readonly property string pageTitle: page === "notifications" ? "Notifications"
        : page === "audio" ? "Audio & Media"
        : page === "displays" ? "Displays"
        : page === "wifi" ? "Wi-Fi"
        : page === "bluetooth" ? "Bluetooth"
        : page === "system" ? "System Monitor"
        : page === "settings" ? "Settings" : "Dashboard"

    readonly property string pageSubtitle: {
        if (page === "home") return Qt.formatDateTime(sysClock.date, "dddd, MMM d · hh:mm AP");
        if (page === "notifications") return Notifications.count > 0 ? `${Notifications.count} active alerts` : "All caught up";
        if (page === "audio") return Audio.hasSink ? (Audio.sink?.description || "PipeWire audio") : "No audio output";
        if (page === "wifi") return Net.statusText;
        if (page === "bluetooth") return Net.btAvailable ? (Net.btEnabled ? `${Net.btConnectedCount} connected` : "Bluetooth off") : "Unavailable";
        if (page === "system") return GameMode.active ? "Game Mode · telemetry paused" : "Live hardware analytics";
        return "Shell layout, behavior & shortcuts";
    }

    readonly property var destinations: [
        { key: "home", title: "Home", icon: "󰋜" },
        { key: "notifications", title: "Alerts", icon: "󰂚", badge: Notifications.count },
        { key: "audio", title: "Audio", icon: "󰕾" },
        { key: "displays", title: "Displays", icon: "󰍹" },
        { key: "wifi", title: "Wi-Fi", icon: "󰖩" },
        { key: "bluetooth", title: "Bluetooth", icon: "󰂯" },
        { key: "system", title: "System", icon: "󰍛" },
        { key: "settings", title: "Settings", icon: "󰒓" }
    ]

    // Persistent navigation rail with smooth sliding active indicator
    PanelCard {
        id: rail
        Layout.preferredWidth: 168
        Layout.fillHeight: true

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 4

            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 42
                spacing: 10

                Rectangle {
                    Layout.preferredWidth: 32
                    Layout.preferredHeight: 32
                    radius: Appearance.radiusMedium
                    color: Colors.accentSurface
                    border.width: 1
                    border.color: Colors.accentOutline
                    Text {
                        anchors.centerIn: parent
                        text: "󰀻"
                        color: Colors.accentColor
                        font.family: Appearance.iconFont
                        font.pixelSize: Appearance.iconSizeLarge - 1
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    Text {
                        text: "DESKTOP"
                        color: Colors.textDim
                        font.family: Appearance.fontFamily
                        font.pixelSize: 9
                        font.weight: Font.Bold
                        font.letterSpacing: 1.1
                    }
                    Text {
                        text: "Dashboard"
                        color: Colors.foregroundColor
                        font.family: Appearance.fontFamily
                        font.pixelSize: Appearance.fontSizeSmall + 1
                        font.weight: Font.DemiBold
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                Layout.topMargin: 2
                Layout.bottomMargin: 2
                color: Colors.divider
            }

            Item {
                id: navListArea
                Layout.fillWidth: true
                Layout.preferredHeight: root.destinations.length * 44

                // Sliding active pill behind the selected destination
                Rectangle {
                    id: activePill
                    x: 0
                    y: root.pageIndex * 44
                    width: parent.width
                    height: 40
                    radius: Appearance.radiusMedium
                    color: Colors.accentSurface
                    border.width: 1
                    border.color: Colors.accentOutline

                    Behavior on y {
                        NumberAnimation { duration: Appearance.animNormal; easing.type: Appearance.easingEmphasized }
                    }

                    Rectangle {
                        width: 3
                        height: 20
                        radius: 1.5
                        anchors.left: parent.left
                        anchors.leftMargin: 2
                        anchors.verticalCenter: parent.verticalCenter
                        color: Colors.accentColor
                    }
                }

                Column {
                    anchors.fill: parent
                    spacing: 4

                    Repeater {
                        model: root.destinations
                        delegate: Item {
                            id: navItem
                            required property var modelData
                            readonly property bool selected: root.page === modelData.key
                            width: navListArea.width
                            height: 40

                            StateLayer {
                                id: navState
                                anchors.fill: parent
                                radius: Appearance.radiusMedium
                                stateColor: navItem.selected ? Colors.accentColor : Colors.foregroundColor
                                onClicked: root.page = navItem.modelData.key
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 13
                                anchors.rightMargin: 10
                                spacing: 10

                                Text {
                                    text: navItem.modelData.icon
                                    color: navItem.selected ? Colors.accentColor : Colors.textMuted
                                    font.family: Appearance.iconFont
                                    font.pixelSize: Appearance.iconSize + 1
                                    Behavior on color { ColorAnimation { duration: Appearance.animFast } }
                                }
                                Text {
                                    text: navItem.modelData.title
                                    color: navItem.selected ? Colors.foregroundColor : Colors.textMuted
                                    font.family: Appearance.fontFamily
                                    font.pixelSize: Appearance.fontSizeSmall + 1
                                    font.weight: navItem.selected ? Font.DemiBold : Font.Medium
                                    Layout.fillWidth: true
                                    Behavior on color { ColorAnimation { duration: Appearance.animFast } }
                                }

                                // Notification count badge
                                Rectangle {
                                    visible: !!navItem.modelData.badge && navItem.modelData.badge > 0
                                    Layout.preferredWidth: 18
                                    Layout.preferredHeight: 18
                                    radius: 9
                                    color: Colors.danger
                                    Text {
                                        anchors.centerIn: parent
                                        text: (navItem.modelData.badge ?? 0) > 9 ? "9+" : String(navItem.modelData.badge ?? "")
                                        color: Colors.backgroundColor
                                        font.family: Appearance.fontFamily
                                        font.pixelSize: 9
                                        font.bold: true
                                    }
                                }
                            }
                        }
                    }
                }
            }

            Item { Layout.fillHeight: true }

            // Quick session lock button right at the bottom of the rail
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 36
                radius: Appearance.radiusMedium
                color: Colors.surfaceSubtle
                border.width: 1
                border.color: Colors.outline

                Row {
                    anchors.centerIn: parent
                    spacing: 7
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "󰌾"
                        color: Colors.textMuted
                        font.family: Appearance.iconFont
                        font.pixelSize: Appearance.iconSizeSmall
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Lock"
                        color: Colors.textMuted
                        font.family: Appearance.fontFamily
                        font.pixelSize: Appearance.fontSizeSmall
                        font.weight: Font.DemiBold
                    }
                }

                StateLayer {
                    anchors.fill: parent
                    radius: parent.radius
                    onClicked: OverlayState.lock()
                }
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 2
                text: "QUICKSHELL"
                color: Colors.textDim
                font.family: Appearance.fontFamily
                font.pixelSize: 9
                font.weight: Font.Bold
                font.letterSpacing: 1.3
            }
        }
    }

    Item {
        id: mainContent
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredHeight: 530
        implicitHeight: 530

        Item {
            id: header
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: 60

            Column {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3
                Text {
                    text: root.pageTitle
                    color: Colors.foregroundColor
                    font.family: Appearance.fontFamily
                    font.pixelSize: Appearance.fontSizeTitle
                    font.weight: Font.Bold
                }
                Text {
                    text: root.pageSubtitle
                    color: Colors.textMuted
                    font.family: Appearance.fontFamily
                    font.pixelSize: Appearance.fontSizeSmall
                }
            }

            // Interactive Game Mode status pill
            Rectangle {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                implicitWidth: statusRow.implicitWidth + 24
                height: 32
                radius: 16
                color: GameMode.active ? Colors.alpha(Colors.warning, 0.14) : Colors.accentSurface
                border.width: 1
                border.color: GameMode.active ? Colors.alpha(Colors.warning, 0.36) : Colors.accentOutline

                Behavior on color { ColorAnimation { duration: Appearance.animFast } }
                Behavior on border.color { ColorAnimation { duration: Appearance.animFast } }

                Row {
                    id: statusRow
                    anchors.centerIn: parent
                    spacing: 7
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 7
                        height: 7
                        radius: 3.5
                        color: GameMode.active ? Colors.warning : Colors.accentColor
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: GameMode.active ? "PERFORMANCE" : "READY"
                        color: Colors.foregroundColor
                        font.family: Appearance.fontFamily
                        font.pixelSize: 9
                        font.weight: Font.Bold
                        font.letterSpacing: 0.7
                    }
                }

                StateLayer {
                    anchors.fill: parent
                    radius: parent.radius
                    onClicked: GameMode.toggleManual()
                }
            }
        }

        Loader {
            id: pageLoader
            anchors.top: header.bottom
            anchors.topMargin: 10
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            sourceComponent: root.page === "notifications" ? notificationsPage
                : root.page === "audio" ? audioPage
                : root.page === "displays" ? displaysPage
                : root.page === "wifi" ? wifiPage
                : root.page === "bluetooth" ? bluetoothPage
                : root.page === "system" ? systemPage
                : root.page === "settings" ? settingsPage : overview
            opacity: 1
            transform: Translate { id: pageSlide; y: 0 }
            onSourceComponentChanged: pageTransition.restart()
        }

        ParallelAnimation {
            id: pageTransition
            NumberAnimation { target: pageLoader; property: "opacity"; from: 0; to: 1; duration: Appearance.animFast; easing.type: Appearance.easingStandard }
            NumberAnimation { target: pageSlide; property: "y"; from: 10; to: 0; duration: Appearance.animNormal; easing.type: Appearance.easingEmphasized }
        }
    }

    Component {
        id: overview
        RowLayout {
            spacing: 14

            // Left column: Quick Settings + Sliders
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 12

                PanelCard {
                    Layout.fillWidth: true
                    implicitHeight: quickContent.implicitHeight + 28

                    ColumnLayout {
                        id: quickContent
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 10

                        SectionLabel { icon: "󰐥"; text: "Quick Settings" }

                        GridLayout {
                            Layout.fillWidth: true
                            columns: 2
                            columnSpacing: 8
                            rowSpacing: 8

                            QuickToggle {
                                Layout.fillWidth: true
                                icon: Net.icon
                                label: "Wi-Fi"
                                active: Net.wifiEnabled
                                subLabel: Net.wifiEnabled ? (Net.connectedWifi?.name ?? "Enabled") : "Disabled"
                                hasDetails: true
                                onClicked: Net.toggleWifi()
                                onDetailsClicked: root.page = "wifi"
                            }
                            QuickToggle {
                                Layout.fillWidth: true
                                icon: Net.btEnabled ? "󰂯" : "󰂲"
                                label: "Bluetooth"
                                active: Net.btEnabled
                                subLabel: Net.btAvailable ? (Net.btEnabled ? (Net.btConnectedCount > 0 ? `${Net.btConnectedCount} connected` : "On") : "Disabled") : "Unavailable"
                                hasDetails: true
                                onClicked: Net.toggleBluetooth()
                                onDetailsClicked: root.page = "bluetooth"
                            }
                            QuickToggle {
                                Layout.fillWidth: true
                                icon: Notifications.dnd ? "󰂛" : "󰂚"
                                label: "Alerts"
                                active: !Notifications.dnd
                                subLabel: Notifications.dnd ? "Muted (DND)" : (Notifications.count > 0 ? `${Notifications.count} unread` : "On")
                                hasDetails: true
                                onClicked: Notifications.toggleDnd()
                                onDetailsClicked: root.page = "notifications"
                            }
                            QuickToggle {
                                Layout.fillWidth: true
                                icon: Caffeine.active ? "󰅶" : "󰾪"
                                label: "Caffeine"
                                active: Caffeine.active
                                subLabel: Caffeine.active ? "Screen Awake" : "Normal Sleep"
                                onClicked: Caffeine.toggle()
                            }
                            QuickToggle {
                                Layout.fillWidth: true
                                icon: "󰊴"
                                label: "Game Mode"
                                active: GameMode.active
                                subLabel: GameMode.manualOverride
                                    ? (GameMode.active ? "Manual · On" : "Manual · Off")
                                    : (GameMode.active ? "Active" : "Automatic")
                                onClicked: GameMode.toggleManual()
                            }
                            QuickToggle {
                                Layout.fillWidth: true
                                icon: "󰸉"
                                label: "Wallpaper"
                                active: false
                                subLabel: "Open gallery"
                                onClicked: OverlayState.toggleWallpaper()
                            }
                        }
                    }
                }

                PanelCard {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: 146

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 11

                        RowLayout {
                            Layout.fillWidth: true
                            SectionLabel { icon: "󰕾"; text: "Levels"; Layout.fillWidth: true }
                            Rectangle {
                                implicitWidth: audioLink.implicitWidth + 14
                                implicitHeight: 24
                                radius: 12
                                color: "transparent"
                                Text {
                                    id: audioLink
                                    anchors.centerIn: parent
                                    text: "Audio & Media ›"
                                    color: Colors.accentColor
                                    font.family: Appearance.fontFamily
                                    font.pixelSize: Appearance.fontSizeSmall
                                    font.weight: Font.Medium
                                }
                                StateLayer {
                                    anchors.fill: parent
                                    radius: 12
                                    stateColor: Colors.accentColor
                                    onClicked: root.page = "audio"
                                }
                            }
                        }

                        Text {
                            visible: !Audio.hasSink
                            text: "No audio output device is available. Check that PipeWire is running."
                            color: Colors.textMuted
                            font.family: Appearance.fontFamily
                            font.pixelSize: Appearance.fontSizeSmall
                            wrapMode: Text.Wrap
                            Layout.fillWidth: true
                        }

                        GlassSlider {
                            visible: Audio.hasSink
                            Layout.fillWidth: true
                            icon: Audio.volumeIcon
                            iconClickable: true
                            muted: Audio.muted
                            value: Audio.volume
                            onMoved: val => Audio.setVolume(val)
                            onIconClicked: Audio.toggleMute()
                        }

                        GlassSlider {
                            visible: Brightness.available
                            Layout.fillWidth: true
                            icon: Brightness.icon
                            from: 1
                            to: 100
                            stepSize: 0.05
                            value: Brightness.percent
                            onMoved: val => Brightness.setPercent(val)
                        }

                        Text {
                            visible: !Brightness.available
                            text: "No display brightness control detected."
                            color: Colors.textDim
                            font.family: Appearance.fontFamily
                            font.pixelSize: Appearance.fontSizeSmall
                            Layout.fillWidth: true
                        }

                        Item { Layout.fillHeight: true }
                    }
                }
            }

            // Right column: Now Playing mini-card + Live System Overview
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 12

                // Mini Media Player Card on Home
                PanelCard {
                    Layout.fillWidth: true
                    implicitHeight: miniMediaCol.implicitHeight + 28
                    highlighted: Media.activePlaying

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.page = "audio"
                    }

                    ColumnLayout {
                        id: miniMediaCol
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 10

                        RowLayout {
                            Layout.fillWidth: true
                            SectionLabel { icon: "󰎆"; text: "Now Playing"; Layout.fillWidth: true }
                            CavaVisualizer {
                                visible: Media.activePlaying
                                barCount: 6
                                maxHeight: 14
                                barWidth: 2
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 12

                            Rectangle {
                                Layout.preferredWidth: 52
                                Layout.preferredHeight: 52
                                radius: Appearance.cardRadius
                                color: Colors.accentSurface
                                border.width: 1
                                border.color: Colors.accentOutline
                                clip: true

                                Image {
                                    anchors.fill: parent
                                    visible: Media.artUrl.length > 0
                                    source: Media.artUrl
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                }
                                Text {
                                    anchors.centerIn: parent
                                    visible: Media.artUrl.length === 0
                                    text: Media.hasPlayer ? "󰎆" : "󰝛"
                                    color: Colors.accentColor
                                    font.family: Appearance.iconFont
                                    font.pixelSize: 22
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2
                                Text {
                                    Layout.fillWidth: true
                                    text: Media.hasPlayer ? (Media.title || Media.identity || "Media") : "Nothing playing"
                                    color: Colors.foregroundColor
                                    font.family: Appearance.fontFamily
                                    font.pixelSize: Appearance.fontSize
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: Media.hasPlayer
                                        ? (Media.artist || Media.album || Media.identity || "Media player")
                                        : "Start playback in any app"
                                    color: Colors.textMuted
                                    font.family: Appearance.fontFamily
                                    font.pixelSize: Appearance.fontSizeSmall
                                    elide: Text.ElideRight
                                }
                            }

                            Row {
                                visible: Media.hasPlayer
                                spacing: 4

                                Rectangle {
                                    width: 30; height: 30; radius: 15
                                    color: Colors.surfaceSubtle
                                    Text { anchors.centerIn: parent; text: "󰒮"; color: Colors.foregroundColor; font.family: Appearance.iconFont; font.pixelSize: 13 }
                                    StateLayer { anchors.fill: parent; radius: 15; onClicked: Media.previous() }
                                }
                                Rectangle {
                                    width: 34; height: 34; radius: 17
                                    color: Colors.accentColor
                                    Text {
                                        anchors.centerIn: parent
                                        text: Media.activePlaying ? "󰏤" : "󰐊"
                                        color: Colors.accentForeground
                                        font.family: Appearance.iconFont
                                        font.pixelSize: 14
                                    }
                                    StateLayer { anchors.fill: parent; radius: 17; stateColor: Colors.accentForeground; onClicked: Media.togglePlaying() }
                                }
                                Rectangle {
                                    width: 30; height: 30; radius: 15
                                    color: Colors.surfaceSubtle
                                    Text { anchors.centerIn: parent; text: "󰒭"; color: Colors.foregroundColor; font.family: Appearance.iconFont; font.pixelSize: 13 }
                                    StateLayer { anchors.fill: parent; radius: 15; onClicked: Media.next() }
                                }
                            }
                        }

                        // Compact click-to-open footer
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 3
                            radius: 1.5
                            visible: Media.hasPlayer && Media.length > 0
                            color: Colors.surfaceRaised
                            Rectangle {
                                width: parent.width * Math.max(0, Math.min(1, Media.position / Math.max(1, Media.length)))
                                height: parent.height
                                radius: 1.5
                                color: Colors.accentColor
                                Behavior on width { NumberAnimation { duration: Appearance.animFast } }
                            }
                        }
                    }
                }

                // System Overview Card
                PanelCard {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: 200

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 10

                        RowLayout {
                            Layout.fillWidth: true
                            SectionLabel { icon: "󰍛"; text: "System Overview"; Layout.fillWidth: true }
                            Text {
                                text: "Details ›"
                                color: Colors.accentColor
                                font.family: Appearance.fontFamily
                                font.pixelSize: Appearance.fontSizeSmall
                                font.weight: Font.Medium
                            }
                        }

                        GridLayout {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            columns: 2
                            columnSpacing: 8
                            rowSpacing: 8

                            GaugeCard {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                icon: "󰍛"
                                label: "CPU"
                                value: SysMonitor.cpuUsage
                                unit: "%"
                                accent: SysMonitor.cpuUsage > 85 ? Colors.danger : Colors.accentColor
                            }
                            GaugeCard {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                icon: "󰘚"
                                label: "Memory"
                                value: SysMonitor.memoryUsage
                                unit: "%"
                                accent: SysMonitor.memoryUsage > 85 ? Colors.danger : Colors.info
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            Text {
                                text: SysMonitor.temperature >= 0 ? `󰔄 ${SysMonitor.temperature}°C` : "󰔄 --"
                                color: SysMonitor.temperature >= 85 ? Colors.danger : Colors.textMuted
                                font.family: Appearance.iconFont
                                font.pixelSize: Appearance.fontSizeSmall
                            }
                            Item { Layout.fillWidth: true }
                            Text {
                                text: `󰋊 ${SysMonitor.diskUsage}% root`
                                color: Colors.textMuted
                                font.family: Appearance.iconFont
                                font.pixelSize: Appearance.fontSizeSmall
                            }
                        }
                    }

                    StateLayer {
                        anchors.fill: parent
                        radius: parent.radius
                        onClicked: root.page = "system"
                    }
                }
            }
        }
    }

    Component { id: notificationsPage; NotificationsPage {} }
    Component { id: audioPage; AudioPage {} }
    Component { id: displaysPage; BrightnessPage {} }
    Component { id: wifiPage; WifiPage {} }
    Component { id: bluetoothPage; BluetoothPage {} }
    Component { id: systemPage; SystemPage {} }
    Component { id: settingsPage; SettingsPage { onNavigate: page => root.page = page } }
}
