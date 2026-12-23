import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs.config
import qs.config.components
import qs.modules.bar.widgets
import qs.modules.panel
import qs.services

Scope {
    id: root

    readonly property string focusedScreen: Hyprland.focusedMonitor?.name ?? ""

    IpcHandler {
        target: "notifications"
        function toggle(): void {
            PanelState.toggle(root.focusedScreen);
        }
        function open(): void {
            PanelState.setOpen(root.focusedScreen, true);
        }
        function close(): void {
            PanelState.closeAll();
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            visible: true
            WlrLayershell.namespace: "quickshell:bar"
            WlrLayershell.layer: UserSettings.layout("bar", { layer: "top" }).layer === "under" ? WlrLayer.Bottom : WlrLayer.Top
            property bool pointerInBar: false
            readonly property bool widgetMode: UserSettings.barMode.startsWith("widget")
            readonly property bool autoHide: UserSettings.barMode.endsWith("autohide")
            readonly property bool barShown: !OverlayState.barHidden && (!autoHide || pointerInBar || panelOpen)
            readonly property int barHeight: widgetMode ? Appearance.barHeight : 44
            readonly property real barScale: UserSettings.layout("bar", { scale: 1 }).scale

            Timer {
                id: autoHideTimer
                interval: 800
                repeat: false
                onTriggered: win.pointerInBar = false
            }

            IdleInhibitor {
                window: win
                enabled: Caffeine.active
            }

            readonly property bool panelOpen: PanelState.isOpen(modelData.name)
            onPanelOpenChanged: if (panelOpen) autoHideTimer.stop()

            anchors { top: true; left: true; right: true }

            exclusiveZone: !win.widgetMode && win.barShown
                ? win.barHeight * win.barScale
                : 0

            implicitHeight: modelData.height
            color: "transparent"

            mask: Region {
                item: win.barShown ? barCapsule : null
                Region { item: win.barShown && win.panelOpen ? dropdownHost : null }
                Region { item: win.autoHide && !win.barShown ? revealZone : null }
            }

            Item {
                id: revealZone
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                height: 3
                visible: win.autoHide && !win.barShown && !OverlayState.barHidden
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    onEntered: { win.pointerInBar = true; autoHideTimer.stop(); }
                }
            }

            HyprlandFocusGrab {
                windows: [win]
                active: win.panelOpen && !OverlayState.barHidden
                onCleared: PanelState.setOpen(win.modelData.name, false)
            }

            Shortcut {
                enabled: win.panelOpen
                sequences: ["Escape"]
                onActivated: PanelState.setOpen(win.modelData.name, false)
            }

            Connections {
                target: OverlayState
                function onBarHiddenChanged() {
                    if (OverlayState.barHidden && win.panelOpen)
                        PanelState.setOpen(win.modelData.name, false);
                }
            }

            // ---------------- Physical bar / floating widget ----------------
            Item {
                id: pillRow
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                height: win.barHeight
                property real reveal: win.barShown ? 1 : 0
                opacity: reveal
                enabled: !OverlayState.barHidden

                transform: Translate { y: (1 - pillRow.reveal) * -12 }
                Behavior on reveal { NumberAnimation { duration: Appearance.animNormal; easing.type: Appearance.easingStandard } }

                GlassCard {
                    id: barCapsule
                    x: win.widgetMode ? UserSettings.position("bar", 0.5, 0.01).x * Math.max(0, win.width - width) : 14
                    y: win.widgetMode ? UserSettings.position("bar", 0.5, 0.01).y * Math.max(0, win.height - height) : 6
                    height: win.widgetMode ? parent.height - 10 : parent.height - 10
                    width: win.widgetMode
                        ? Math.min(Math.max(1, win.width - 24), Math.max(barContent.implicitWidth + 32, 720))
                        : Math.max(1, win.width - 28)
                    transform: Scale {
                        origin.x: win.widgetMode ? 0 : barCapsule.width / 2
                        origin.y: 0
                        xScale: win.widgetMode ? win.barScale : 1
                        yScale: win.barScale
                    }
                    cardRadius: win.widgetMode ? height / 2 : Appearance.radiusLarge
                    surfaceOpacity: win.widgetMode ? Appearance.surfaceOpacity : Appearance.barOpacity
                    borderColor: win.panelOpen ? Colors.outlineStrong : Colors.outline
                    borderWidth: 1
                    shadowRadius: win.widgetMode ? Appearance.shadowRadiusMedium : Appearance.shadowRadiusSmall
                    shadowOffset: Appearance.shadowOffsetSmall

                    HoverHandler {
                        enabled: win.autoHide
                        onHoveredChanged: {
                            if (hovered) { win.pointerInBar = true; autoHideTimer.stop(); }
                            else if (!win.panelOpen) autoHideTimer.restart();
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        z: 10
                        enabled: UserSettings.layoutEditMode
                        visible: UserSettings.layoutEditMode
                        cursorShape: UserSettings.layoutEditMode ? Qt.SizeAllCursor : Qt.ArrowCursor
                        drag.target: barCapsule
                        onReleased: UserSettings.savePosition("bar",
                            barCapsule.x / Math.max(1, win.width - barCapsule.width),
                            barCapsule.y / Math.max(1, win.height - barCapsule.height))
                    }

                    Rectangle {
                        z: 11
                        visible: UserSettings.layoutEditMode
                        width: 18; height: 18; radius: 5
                        anchors.right: parent.right; anchors.bottom: parent.bottom
                        color: Colors.accentColor
                        Text { anchors.centerIn: parent; text: "↘"; color: Colors.accentForeground; font.pixelSize: 12 }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.SizeFDiagCursor
                            property real initialScale: 1
                            property real initialX: 0
                            property real initialY: 0
                            onPressed: function(mouse) {
                                initialScale = UserSettings.layout("bar", { scale: 1 }).scale;
                                initialX = mouse.x; initialY = mouse.y;
                            }
                            onPositionChanged: function(mouse) {
                                if (pressed) UserSettings.setLayout("bar", {
                                    scale: Math.max(0.65, Math.min(1.8, initialScale + ((mouse.x - initialX) + (mouse.y - initialY)) / 180)),
                                    layer: UserSettings.layout("bar", { layer: "top" }).layer
                                });
                            }
                        }
                    }

                    RowLayout {
                        id: barContent
                        anchors.fill: parent
                        anchors.leftMargin: win.widgetMode ? 12 : 16
                        anchors.rightMargin: win.widgetMode ? 12 : 14
                        spacing: 10

                        Workspaces { id: workspacesContent }

                        Item { Layout.fillWidth: true }

                        RowLayout {
                            id: centerContent
                            spacing: 8

                            MediaPill {
                                id: mediaWidget
                                screenName: win.modelData.name
                            }

                            Clock {
                                id: clockWidget
                                screenName: win.modelData.name
                            }
                        }

                        Item { Layout.fillWidth: true }

                        RowLayout {
                            id: statusContent
                            spacing: 3

                            // Subtle active Game Mode badge
                            Rectangle {
                                visible: GameMode.active
                                Layout.preferredWidth: 8
                                Layout.preferredHeight: 8
                                Layout.rightMargin: 5
                                radius: 4
                                color: Colors.warning
                                ToolTip.visible: gmHover.hovered
                                ToolTip.text: "Game Mode active"
                                HoverHandler { id: gmHover }
                            }

                            Volume {
                                id: volumeWidget
                                compact: true
                                screenName: win.modelData.name
                            }
                            Backlight {
                                id: backlightWidget
                                compact: true
                                screenName: win.modelData.name
                            }
                            Battery {
                                id: batteryWidget
                                compact: true
                            }
                            Network {
                                id: networkWidget
                                compact: true
                                screenName: win.modelData.name
                            }

                            Rectangle {
                                Layout.preferredWidth: 1
                                Layout.preferredHeight: 16
                                Layout.leftMargin: 4
                                Layout.rightMargin: 4
                                color: Colors.divider
                            }

                            NotificationBell {
                                id: notificationWidget
                                panelOpen: win.panelOpen
                                onTogglePanel: PanelState.toggle(win.modelData.name, "notifications")
                                onToggleDnd: Notifications.toggleDnd()
                            }

                            Tray { id: trayWidget }

                            Rectangle {
                                id: expandButton
                                Layout.preferredWidth: 30
                                Layout.preferredHeight: 28
                                radius: Appearance.radiusMedium
                                color: win.panelOpen
                                    ? Colors.accentSurface
                                    : (expandClickArea.containsMouse ? Colors.surfaceHover : "transparent")
                                border.width: win.panelOpen ? 1 : 0
                                border.color: Colors.accentOutline
                                scale: expandClickArea.pressed ? 0.92 : 1

                                Behavior on color { ColorAnimation { duration: Appearance.animFast } }
                                Behavior on scale { NumberAnimation { duration: Appearance.animInstant; easing.type: Appearance.easingStandard } }

                                Text {
                                    anchors.centerIn: parent
                                    text: "󰅀"
                                    color: win.panelOpen ? Colors.accentColor : Colors.textMuted
                                    font.family: Appearance.iconFont
                                    font.pixelSize: Appearance.iconSizeLarge
                                    rotation: win.panelOpen ? 180 : 0
                                    Behavior on rotation { NumberAnimation { duration: Appearance.animNormal; easing.type: Appearance.easingEmphasized } }
                                    Behavior on color { ColorAnimation { duration: Appearance.animFast } }
                                }

                                MouseArea {
                                    id: expandClickArea
                                    anchors.fill: parent
                                    anchors.topMargin: -6
                                    anchors.bottomMargin: -6
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: PanelState.toggle(win.modelData.name, "home")
                                }
                            }
                        }
                    }
                }
            }

            // ---------------- Control Center dropdown ----------------
            Item {
                id: dropdownHost
                anchors.top: pillRow.bottom
                anchors.topMargin: win.widgetMode ? 8 : 4
                anchors.horizontalCenter: parent.horizontalCenter
                width: win.widgetMode ? Math.min(940, parent.width - 28) : Math.min(1020, parent.width - 28)
                height: win.panelOpen && !OverlayState.barHidden ? bg.implicitHeight + 18 : 0
                clip: true

                Behavior on height {
                    NumberAnimation {
                        duration: win.panelOpen ? Appearance.animSlow : Appearance.animNormal
                        easing.type: win.panelOpen ? Appearance.easingEmphasized : Appearance.easingStandard
                    }
                }

                GlassCard {
                    id: bg
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: 2
                    width: parent.width - 12
                    implicitHeight: Math.min(content.implicitHeight + 36, Math.max(360, win.screen.height - Appearance.barHeight - 40))
                    height: implicitHeight

                    cardRadius: Appearance.radiusLarge + 2
                    surfaceOpacity: Appearance.panelOpacity
                    borderColor: Colors.outlineStrong
                    shadowRadius: Appearance.shadowRadiusLarge
                    shadowOffset: Appearance.shadowOffsetMedium

                    opacity: win.panelOpen && !OverlayState.barHidden ? 1 : 0
                    transform: Scale {
                        origin.x: bg.width / 2
                        origin.y: 0
                        xScale: win.panelOpen ? 1 : 0.94
                        yScale: win.panelOpen ? 1 : 0.92
                        Behavior on xScale { NumberAnimation { duration: Appearance.animNormal; easing.type: Appearance.easingEmphasized } }
                        Behavior on yScale { NumberAnimation { duration: Appearance.animNormal; easing.type: Appearance.easingEmphasized } }
                    }

                    Behavior on opacity {
                        NumberAnimation {
                            duration: win.panelOpen ? Appearance.animFast : Appearance.animInstant
                            easing.type: Appearance.easingStandard
                        }
                    }

                    // Absorb clicks so clicking inside doesn't clear focus grab unexpectedly
                    MouseArea { anchors.fill: parent }

                    ScrollView {
                        id: panelScroll
                        anchors.fill: parent
                        anchors.margins: 18
                        clip: true
                        contentWidth: availableWidth

                        ControlCenterContent {
                            id: content
                            width: panelScroll.availableWidth
                            panelOpen: win.panelOpen
                            opacity: win.panelOpen ? 1 : 0
                            transform: Translate {
                                y: win.panelOpen ? 0 : -6
                                Behavior on y { NumberAnimation { duration: Appearance.animNormal; easing.type: Appearance.easingEmphasized } }
                            }
                            Behavior on opacity { NumberAnimation { duration: Appearance.animFast; easing.type: Appearance.easingStandard } }
                        }
                    }
                }
            }
        }
    }
}
