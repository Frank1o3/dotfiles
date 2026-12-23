import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.config
import qs.config.components
import qs.services

// Reactive glass OSD pill driven directly by shared shell services.
// Reacts to volume/mute (including hardware keys via PipeWire), brightness,
// mic mute, Caffeine, Game Mode, and Do Not Disturb changes.
Scope {
    id: root

    property bool open: false
    property bool mapped: false
    property bool _ready: false

    property string icon: "󰕾"
    property string label: ""
    property string valueText: ""
    property real value: 0
    property bool showProgress: true
    property color accent: Colors.accentColor

    readonly property string focusedScreen: Hyprland.focusedMonitor?.name ?? ""

    function present(iconStr, labelStr, val, valText, hasProgress, accentColor) {
        if (!root._ready) return;
        root.icon = iconStr;
        root.label = labelStr;
        root.value = Math.max(0, Math.min(1, val));
        root.valueText = valText;
        root.showProgress = hasProgress;
        root.accent = accentColor ?? Colors.accentColor;

        closeTimer.stop();
        root.mapped = true;
        root.open = true;
        hideTimer.restart();
    }

    Timer {
        interval: 800
        running: true
        repeat: false
        onTriggered: root._ready = true
    }

    Timer {
        id: hideTimer
        interval: 1650
        repeat: false
        onTriggered: {
            root.open = false;
            closeTimer.restart();
        }
    }

    Timer {
        id: closeTimer
        interval: Math.max(1, Appearance.animNormal)
        repeat: false
        onTriggered: root.mapped = false
    }

    Connections {
        target: Audio
        function onSinkChangedForOsd(volume, muted) {
            root.present(
                Audio.volumeIcon,
                muted ? "Muted" : "Volume",
                muted ? 0 : volume,
                muted ? "Off" : `${Math.round(volume * 100)}%`,
                true,
                muted ? Colors.textMuted : Colors.accentColor
            );
        }
        function onSourceMutedChangedForOsd(muted) {
            root.present(
                Audio.micIcon,
                muted ? "Microphone muted" : "Microphone active",
                muted ? 0 : 1,
                muted ? "Muted" : "Live",
                false,
                muted ? Colors.danger : Colors.success
            );
        }
    }

    Connections {
        target: Brightness
        function onBrightnessChangedForOsd(percent) {
            root.present(
                Brightness.icon,
                "Brightness",
                percent / 100,
                `${percent}%`,
                true,
                Colors.accentColor
            );
        }
    }

    Connections {
        target: Caffeine
        function onActiveChanged() {
            root.present(
                Caffeine.active ? "󰅶" : "󰾪",
                Caffeine.active ? "Caffeine enabled" : "Caffeine disabled",
                Caffeine.active ? 1 : 0,
                Caffeine.active ? "Awake" : "Auto",
                false,
                Caffeine.active ? Colors.accentColor : Colors.textMuted
            );
        }
    }

    Connections {
        target: GameMode
        function onActiveChanged() {
            root.present(
                "󰊴",
                GameMode.active ? "Game Mode on" : "Game Mode off",
                GameMode.active ? 1 : 0,
                GameMode.active ? "Perf" : "Normal",
                false,
                GameMode.active ? Colors.warning : Colors.textMuted
            );
        }
    }

    Connections {
        target: Notifications
        function onDndChanged() {
            root.present(
                Notifications.dnd ? "󰂛" : "󰂚",
                Notifications.dnd ? "Do Not Disturb on" : "Do Not Disturb off",
                Notifications.dnd ? 1 : 0,
                Notifications.dnd ? "Muted" : "Alerts",
                false,
                Notifications.dnd ? Colors.accentColor : Colors.textMuted
            );
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            visible: root.mapped && (root.focusedScreen === "" || modelData.name === root.focusedScreen)
            color: "transparent"
            exclusiveZone: 0
            WlrLayershell.namespace: "quickshell:osd"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            anchors { bottom: true; left: true; right: true }
            margins { bottom: 38 }
            implicitHeight: 92

            mask: Region {}

            GlassCard {
                id: pill
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                width: root.showProgress ? 276 : Math.max(210, contentRow.implicitWidth + 32)
                height: 54
                cardRadius: height / 2
                surfaceOpacity: Appearance.panelOpacity
                borderColor: Colors.outlineStrong
                shadowRadius: Appearance.shadowRadiusMedium
                shadowOffset: Appearance.shadowOffsetMedium

                opacity: root.open ? 1 : 0
                scale: root.open ? 1 : 0.92
                transform: Translate {
                    y: root.open ? 0 : 12
                    Behavior on y { NumberAnimation { duration: Appearance.animNormal; easing.type: Appearance.easingEmphasized } }
                }

                Behavior on opacity { NumberAnimation { duration: Appearance.animFast; easing.type: Appearance.easingStandard } }
                Behavior on scale { NumberAnimation { duration: Appearance.animNormal; easing.type: Appearance.easingEmphasized } }

                RowLayout {
                    id: contentRow
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 16
                    spacing: 12

                    Rectangle {
                        Layout.preferredWidth: 32
                        Layout.preferredHeight: 32
                        radius: 16
                        color: Colors.alpha(root.accent, 0.16)
                        Behavior on color { ColorAnimation { duration: Appearance.animFast } }

                        Text {
                            anchors.centerIn: parent
                            text: root.icon
                            color: root.accent
                            font.family: Appearance.iconFont
                            font.pixelSize: Appearance.iconSize
                            Behavior on color { ColorAnimation { duration: Appearance.animFast } }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 5

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Text {
                                Layout.fillWidth: true
                                text: root.label
                                color: Colors.foregroundColor
                                font.family: Appearance.fontFamily
                                font.pixelSize: Appearance.fontSizeSmall + 1
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }

                            Text {
                                text: root.valueText
                                color: Colors.textMuted
                                font.family: Appearance.monoFont
                                font.pixelSize: Appearance.fontSizeSmall
                                font.weight: Font.DemiBold
                            }
                        }

                        Rectangle {
                            visible: root.showProgress
                            Layout.fillWidth: true
                            Layout.preferredHeight: 5
                            radius: 2.5
                            color: Colors.surfaceRaised
                            clip: true

                            Rectangle {
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                width: parent.width * root.value
                                radius: parent.radius
                                color: root.accent

                                Behavior on width {
                                    NumberAnimation { duration: Appearance.animInstant; easing.type: Appearance.easingStandard }
                                }
                                Behavior on color { ColorAnimation { duration: Appearance.animFast } }
                            }
                        }
                    }
                }
            }
        }
    }
}
