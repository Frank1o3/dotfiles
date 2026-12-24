import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs.config
import qs.config.components
import qs.modules.bar.widgets
import qs.modules.panel
import qs.modules.apps
import qs.services

Scope {
    id: root

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            visible: true
            WlrLayershell.namespace: "quickshell:bar"
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.keyboardFocus: win.panelOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
            property bool pointerInBar: false
            property bool quickControlsOpen: false
            property bool quickEdgeHovered: false
            property bool quickPanelHovered: false
            property real quickAnchorX: -1
            readonly property bool widgetMode: UserSettings.barMode.startsWith("widget")
            readonly property bool autoHide: UserSettings.barMode.endsWith("autohide")
            readonly property bool barShown: !OverlayState.barHidden && (!autoHide || pointerInBar || panelOpen || quickControlsOpen)
            readonly property int barHeight: Appearance.barHeight
            readonly property var dashboardState: PanelState.screens[modelData.name] ?? null
            readonly property bool dashboardOpen: dashboardState !== null
            readonly property string appName: AppWindowState.appFor(modelData.name)
            readonly property var appInfo: AppRegistry.get(appName)
            readonly property bool appOpen: appName.length > 0
            readonly property int quickControlsWidth: 360
            readonly property int quickControlsHeight: 410
            readonly property int panelWidth: dashboardOpen ? 800 : ((appInfo?.width ?? 680) + 28)
            readonly property int panelHeight: {
                if (dashboardOpen)
                    return 538;
                const contentHeight = AppWindowState.isExpanded(modelData.name)
                    ? (appInfo?.expandedHeight ?? appInfo?.height ?? 390)
                    : (appInfo?.height ?? 390);
                return contentHeight + 28;
            }
            readonly property real panelX: {
                if (dashboardOpen)
                    return (width - panelWidth) / 2;
                if (appInfo?.centered === true)
                    return (width - panelWidth) / 2;
                const anchor = AppWindowState.anchorFor(modelData.name);
                if (anchor < 0)
                    return (width - panelWidth) / 2;
                return Math.max(14, Math.min(width - panelWidth - 14, anchor - panelWidth / 2));
            }

            Timer {
                id: autoHideTimer
                interval: 800
                repeat: false
                onTriggered: win.pointerInBar = false
            }

            Timer {
                id: quickCloseTimer
                interval: 450
                repeat: false
                onTriggered: {
                    if (!win.quickEdgeHovered && !win.quickPanelHovered)
                        win.quickControlsOpen = false;
                }
            }

            IdleInhibitor {
                window: win
                enabled: Caffeine.active
            }

            readonly property bool panelOpen: dashboardOpen || appOpen
            onPanelOpenChanged: {
                if (panelOpen) {
                    autoHideTimer.stop();
                    quickCloseTimer.stop();
                    quickControlsOpen = false;
                }
            }

            function showQuickControls(anchorX) {
                if (OverlayState.barHidden)
                    return;
                PanelState.close(modelData.name);
                quickAnchorX = anchorX ?? (width - 48);
                quickControlsOpen = true;
                quickCloseTimer.stop();
            }

            Shortcut {
                enabled: win.panelOpen
                sequences: ["Escape"]
                onActivated: PanelState.close(win.modelData.name)
            }

            anchors { top: true; left: true; right: true }

            exclusiveZone: !win.widgetMode && win.barShown
                ? win.barHeight
                : 0

            implicitHeight: modelData.height
            color: "transparent"

            mask: Region {
                item: win.barShown ? barCapsule : null
                Region { item: win.autoHide && !win.barShown ? revealZone : null }
                Region { item: win.panelOpen ? panelCapsule : null }
                Region { item: win.quickControlsOpen ? quickControlsCapsule : null }
                Region { item: !OverlayState.barHidden ? quickEdgeTrigger : null }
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

            // The bar's right edge remains a hover target while auto-hidden.
            Item {
                id: quickEdgeTrigger
                x: barCapsule.x + barCapsule.width - width
                y: barCapsule.y + barCapsule.height - 1
                width: 6
                height: 112
                visible: !OverlayState.barHidden

                HoverHandler {
                    onHoveredChanged: {
                        win.quickEdgeHovered = hovered;
                        if (hovered) {
                            const point = quickEdgeTrigger.mapToItem(pillRow, quickEdgeTrigger.width / 2, 0);
                            win.showQuickControls(point.x);
                        } else {
                            quickCloseTimer.restart();
                        }
                    }
                }
            }

            Connections {
                target: OverlayState
                function onBarHiddenChanged() {
                    if (OverlayState.barHidden && win.panelOpen)
                        PanelState.close(win.modelData.name);
                    if (OverlayState.barHidden) {
                        quickCloseTimer.stop();
                        win.quickControlsOpen = false;
                    }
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
                    x: (win.width - width) / 2
                    y: 6
                    height: parent.height - 10
                    width: Math.min(940, Math.max(1, win.width - 28))
                    cardRadius: Appearance.radiusLarge
                    bottomLeftRadius: win.panelOpen || win.quickControlsOpen ? 0 : Appearance.radiusLarge
                    bottomRightRadius: win.panelOpen || win.quickControlsOpen ? 0 : Appearance.radiusLarge
                    surfaceOpacity: win.panelOpen || win.quickControlsOpen ? Appearance.panelOpacity : Appearance.barOpacity
                    borderColor: win.panelOpen || win.quickControlsOpen ? Colors.outlineStrong : Colors.outline
                    borderWidth: 1
                    shadowRadius: Appearance.shadowRadiusSmall
                    shadowOffset: Appearance.shadowOffsetSmall

                    HoverHandler {
                        enabled: win.autoHide
                        onHoveredChanged: {
                            if (hovered) { win.pointerInBar = true; autoHideTimer.stop(); }
                            else if (!win.panelOpen) autoHideTimer.restart();
                        }
                    }

                    Item {
                        id: barContent
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14

                        Workspaces {
                            id: workspacesContent
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        RowLayout {
                            id: centerContent
                            anchors.centerIn: parent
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

                        RowLayout {
                            id: statusContent
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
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
                                onOpenAppRequested: appName => {
                                    const point = backlightWidget.mapToItem(pillRow, backlightWidget.width / 2, backlightWidget.height / 2);
                                    AppWindowState.open(appName, win.modelData.name, point.x);
                                }
                            }
                            Battery {
                                id: batteryWidget
                                compact: true
                            }
                            Network {
                                id: networkWidget
                                compact: true
                                screenName: win.modelData.name
                                onOpenAppRequested: appName => {
                                    const point = networkWidget.mapToItem(pillRow, networkWidget.width / 2, networkWidget.height / 2);
                                    AppWindowState.open(appName, win.modelData.name, point.x);
                                }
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
                                panelOpen: win.dashboardOpen
                                screenName: win.modelData.name
                                onTogglePanel: PanelState.toggle(win.modelData.name, "notifications")
                                onToggleDnd: Notifications.toggleDnd()
                            }

                            Tray { id: trayWidget }

                            Rectangle {
                                id: quickControlsButton
                                Layout.preferredWidth: 30
                                Layout.preferredHeight: 28
                                radius: Appearance.radiusMedium
                                color: win.quickControlsOpen
                                    ? Colors.accentSurface
                                    : (quickControlsMouse.containsMouse ? Colors.surfaceHover : "transparent")
                                border.width: win.quickControlsOpen ? 1 : 0
                                border.color: Colors.accentOutline
                                scale: quickControlsMouse.pressed ? 0.92 : 1

                                Behavior on color { ColorAnimation { duration: Appearance.animFast } }
                                Behavior on scale { NumberAnimation { duration: Appearance.animInstant; easing.type: Appearance.easingStandard } }

                                Text {
                                    anchors.centerIn: parent
                                    text: "󰒓"
                                    color: win.quickControlsOpen ? Colors.accentColor : Colors.textMuted
                                    font.family: Appearance.iconFont
                                    font.pixelSize: Appearance.iconSize
                                }

                                HoverHandler {
                                    onHoveredChanged: {
                                        win.quickEdgeHovered = hovered;
                                        if (hovered) {
                                            const point = quickControlsButton.mapToItem(pillRow, quickControlsButton.width / 2, quickControlsButton.height / 2);
                                            win.showQuickControls(point.x);
                                        } else {
                                            quickCloseTimer.restart();
                                        }
                                    }
                                }

                                MouseArea {
                                    id: quickControlsMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    ToolTip.visible: containsMouse
                                    ToolTip.delay: 450
                                    ToolTip.text: "Quick controls"
                                    onClicked: {
                                        const point = quickControlsButton.mapToItem(pillRow, quickControlsButton.width / 2, quickControlsButton.height / 2);
                                        win.showQuickControls(point.x);
                                    }
                                }
                            }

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

            GlassCard {
                id: panelCapsule
                // Keep the capsule mapped while its close animation fades out.
                visible: win.panelOpen || opacity > 0.01
                x: win.panelX
                y: barCapsule.y + barCapsule.height - 1
                width: win.panelWidth
                height: win.panelHeight
                opacity: win.panelOpen ? 1 : 0
                scale: win.panelOpen ? 1 : 0.985
                transformOrigin: Item.Top
                cardRadius: Appearance.radiusLarge
                topLeftRadius: 0
                topRightRadius: 0
                surfaceOpacity: Appearance.panelOpacity
                borderColor: Colors.outlineStrong
                shadowRadius: Appearance.shadowRadiusLarge
                shadowOffset: Appearance.shadowOffsetMedium
                showHighlight: false

                Behavior on opacity {
                    NumberAnimation { duration: Appearance.animNormal; easing.type: Appearance.easingStandard }
                }
                Behavior on scale {
                    NumberAnimation { duration: Appearance.animNormal; easing.type: Appearance.easingEmphasized }
                }
                Behavior on width {
                    NumberAnimation { duration: Appearance.animNormal; easing.type: Appearance.easingEmphasized }
                }
                Behavior on height {
                    NumberAnimation { duration: Appearance.animNormal; easing.type: Appearance.easingEmphasized }
                }

                Loader {
                    anchors.fill: parent
                    anchors.margins: 14
                    active: win.panelOpen
                    sourceComponent: win.dashboardOpen ? dashboardContent : appContent
                }
            }

            GlassCard {
                id: quickControlsCapsule
                visible: win.quickControlsOpen || opacity > 0.01
                x: Math.max(14, Math.min(win.width - width - 14, win.quickAnchorX - width + 15))
                y: barCapsule.y + barCapsule.height - 1
                width: win.quickControlsWidth
                height: win.quickControlsHeight
                opacity: win.quickControlsOpen ? 1 : 0
                scale: win.quickControlsOpen ? 1 : 0.985
                transformOrigin: Item.TopRight
                cardRadius: Appearance.radiusLarge
                topRightRadius: 0
                surfaceOpacity: Appearance.panelOpacity
                borderColor: Colors.outlineStrong
                shadowRadius: Appearance.shadowRadiusLarge
                shadowOffset: Appearance.shadowOffsetMedium
                showHighlight: false

                Behavior on opacity {
                    NumberAnimation { duration: Appearance.animNormal; easing.type: Appearance.easingStandard }
                }
                Behavior on scale {
                    NumberAnimation { duration: Appearance.animNormal; easing.type: Appearance.easingEmphasized }
                }

                HoverHandler {
                    onHoveredChanged: {
                        win.quickPanelHovered = hovered;
                        if (hovered)
                            quickCloseTimer.stop();
                        else
                            quickCloseTimer.restart();
                    }
                }

                QuickControlsContent {
                    anchors.fill: parent
                    anchors.margins: 14
                    screenName: win.modelData.name
                    onDismissRequested: win.quickControlsOpen = false
                }
            }

            Component {
                id: dashboardContent
                ControlCenterContent {
                    screenName: win.modelData.name
                    panelOpen: win.dashboardOpen
                }
            }

            Component {
                id: appContent
                AppPanelContent {
                    appName: win.appName
                    screenName: win.modelData.name
                }
            }

        }
    }
}
