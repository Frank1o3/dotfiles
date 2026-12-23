import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.config.components
import qs.modules.panel
import qs.services

ColumnLayout {
    id: root

    spacing: 12
    implicitWidth: 760
    implicitHeight: 420

    property string screenName: ""
    property bool panelOpen: false
    readonly property string page: PanelState.screens[screenName]?.page ?? "home"

    SystemClock {
        id: sysClock
        precision: SystemClock.Minutes
        enabled: root.panelOpen
    }

    readonly property string pageTitle: page === "notifications" ? "Alerts"
        : page === "media" ? "Media" : "Dashboard"

    readonly property string pageSubtitle: {
        if (page === "home") return Qt.formatDateTime(sysClock.date, "dddd, MMM d · hh:mm AP");
        if (page === "notifications") return Notifications.count > 0 ? `${Notifications.count} active alerts` : "All caught up";
        if (page === "media") return Media.hasPlayer ? (Media.title || Media.identity || "Now playing") : "Audio and media controls";
        return "Your desktop at a glance";
    }

    readonly property var destinations: [
        { key: "home", title: "Home", icon: "󰋜" },
        { key: "notifications", title: "Alerts", icon: "󰂚", badge: Notifications.count },
        { key: "media", title: "Media", icon: "󰎆" }
    ]

    RowLayout {
        Layout.fillWidth: true
        Layout.preferredHeight: 54
        spacing: 12

        Rectangle {
            Layout.preferredWidth: 44
            Layout.preferredHeight: 44
            radius: Appearance.radiusLarge
            color: Colors.accentSurface
            border.width: 1
            border.color: Colors.accentOutline

            Text {
                anchors.centerIn: parent
                text: "󰍜"
                color: Colors.accentColor
                font.family: Appearance.iconFont
                font.pixelSize: 22
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            Text {
                text: root.pageTitle
                color: Colors.foregroundColor
                font.family: Appearance.fontFamily
                font.pixelSize: Appearance.fontSizeTitle + 1
                font.weight: Font.Bold
            }

            Text {
                text: root.pageSubtitle
                color: Colors.textMuted
                font.family: Appearance.fontFamily
                font.pixelSize: Appearance.fontSizeSmall + 1
            }
        }

        Rectangle {
            Layout.preferredWidth: statusRow.implicitWidth + 24
            Layout.preferredHeight: 32
            radius: 16
            color: GameMode.active ? Colors.alpha(Colors.warning, 0.14) : Colors.accentSurface
            border.width: 1
            border.color: GameMode.active ? Colors.alpha(Colors.warning, 0.36) : Colors.accentOutline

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

        GlassButton {
            text: "Lock"
            icon: "󰌾"
            onClicked: OverlayState.lock()
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        Repeater {
            model: root.destinations
            delegate: GlassButton {
                required property var modelData
                Layout.fillWidth: true
                text: modelData.badge > 0 ? `${modelData.title} · ${modelData.badge}` : modelData.title
                icon: modelData.icon
                accent: root.page === modelData.key
                onClicked: PanelState.setPage(root.screenName, modelData.key)
            }
        }
    }

    Item {
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true

        Loader {
            id: pageLoader
            anchors.fill: parent
            sourceComponent: root.page === "notifications" ? notificationsPage
                : root.page === "media" ? mediaPage : overview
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

            PanelCard {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumWidth: 320

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 14

                    SectionLabel { icon: "󰐥"; text: "Quick Controls" }

                    QuickToggle {
                        Layout.fillWidth: true
                        icon: Notifications.dnd ? "󰂛" : "󰂚"
                        label: "Do Not Disturb"
                        active: Notifications.dnd
                        subLabel: Notifications.dnd ? "Alerts are muted" : (Notifications.count > 0 ? `${Notifications.count} active alerts` : "Alerts are on")
                        hasDetails: true
                        onClicked: Notifications.toggleDnd()
                        onDetailsClicked: PanelState.setPage(root.screenName, "notifications")
                    }
                    QuickToggle {
                        Layout.fillWidth: true
                        icon: Caffeine.active ? "󰅶" : "󰾪"
                        label: "Caffeine"
                        active: Caffeine.active
                        subLabel: Caffeine.active ? "Screen stays awake" : "Normal sleep behavior"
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

                    Item { Layout.fillHeight: true }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: moreApps.implicitHeight + 20
                        radius: Appearance.cardRadius
                        color: Colors.surfaceSubtle
                        border.width: 1
                        border.color: Colors.outline

                        ColumnLayout {
                            id: moreApps
                            anchors.fill: parent
                            anchors.margins: 11
                            spacing: 5

                            SectionLabel { icon: "󰌌"; text: "More desktop apps" }
                            Text {
                                Layout.fillWidth: true
                                text: "Type > in the app launcher for Displays, Wi-Fi, Bluetooth, System Monitor, and Settings."
                                color: Colors.textMuted
                                font.family: Appearance.fontFamily
                                font.pixelSize: Appearance.fontSizeSmall
                                wrapMode: Text.Wrap
                            }
                        }
                    }
                }
            }

            // Dashboard previews for its Alerts and Media sections.
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 14

                PanelCard {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 16
                        spacing: 12

                        RowLayout {
                            Layout.fillWidth: true
                            SectionLabel { icon: "󰂚"; text: "Alerts"; Layout.fillWidth: true }
                            Text {
                                text: Notifications.count > 0 ? `${Notifications.count} ACTIVE` : "CLEAR"
                                color: Notifications.count > 0 ? Colors.accentColor : Colors.textMuted
                                font.family: Appearance.monoFont
                                font.pixelSize: Appearance.fontSizeXSmall
                                font.weight: Font.Bold
                            }
                        }

                        Item { Layout.fillHeight: true }

                        Text {
                            Layout.fillWidth: true
                            text: Notifications.count > 0
                                ? `${Notifications.count} notification${Notifications.count === 1 ? "" : "s"} waiting for you.`
                                : "You’re all caught up. New notifications will appear here."
                            color: Colors.foregroundColor
                            font.family: Appearance.fontFamily
                            font.pixelSize: Appearance.fontSize + 2
                            font.weight: Font.DemiBold
                            wrapMode: Text.Wrap
                        }

                        Text {
                            Layout.fillWidth: true
                            text: Notifications.dnd ? "Do Not Disturb is enabled." : "Notifications are enabled."
                            color: Colors.textMuted
                            font.family: Appearance.fontFamily
                            font.pixelSize: Appearance.fontSizeSmall
                        }

                        Item { Layout.fillHeight: true }

                        GlassButton {
                            Layout.fillWidth: true
                            text: "Open Alerts"
                            icon: "󰂚"
                            onClicked: PanelState.setPage(root.screenName, "notifications")
                        }
                    }
                }

                PanelCard {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 16
                        spacing: 12

                        RowLayout {
                            Layout.fillWidth: true
                            SectionLabel { icon: "󰎆"; text: "Media"; Layout.fillWidth: true }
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
                                Layout.preferredWidth: 54
                                Layout.preferredHeight: 54
                                radius: Appearance.cardRadius
                                color: Colors.accentSurface
                                border.width: 1
                                border.color: Colors.accentOutline
                                Text {
                                    anchors.centerIn: parent
                                    text: Media.hasPlayer ? "󰎆" : "󰝛"
                                    color: Colors.accentColor
                                    font.family: Appearance.iconFont
                                    font.pixelSize: 24
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 3
                                Text {
                                    Layout.fillWidth: true
                                    text: Media.hasPlayer ? (Media.title || Media.identity || "Now playing") : "Nothing playing"
                                    color: Colors.foregroundColor
                                    font.family: Appearance.fontFamily
                                    font.pixelSize: Appearance.fontSize
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: Media.hasPlayer ? (Media.artist || Media.album || Media.identity || "Media player") : "Start playback in any app"
                                    color: Colors.textMuted
                                    font.family: Appearance.fontFamily
                                    font.pixelSize: Appearance.fontSizeSmall
                                    elide: Text.ElideRight
                                }
                            }
                        }

                        Item { Layout.fillHeight: true }

                        GlassButton {
                            Layout.fillWidth: true
                            text: "Open Media"
                            icon: "󰎆"
                            onClicked: PanelState.setPage(root.screenName, "media")
                        }
                    }
                }
            }
        }
    }

    Component { id: notificationsPage; NotificationsPage {} }
    Component { id: mediaPage; AudioPage {} }
}
