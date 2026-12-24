import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.config
import qs.config.components

Scope {
    id: root

    property bool open: false
    property bool mapped: false
    property string armedCommand: ""
    property int selected: 0
    property bool shiftHeld: false

    onMappedChanged: OverlayState.powerMenuMapped = mapped

    Connections {
        target: OverlayState
        function onPowerMenuToggleRequested() { root.toggle(); }
        function onPowerMenuCloseRequested() { root.hide(); }
    }

    function show() {
        closeTimer.stop();
        selected = 0;
        armedCommand = "";
        shiftHeld = false;
        mapped = true;
        open = true;
        Qt.callLater(() => menuMouse.forceActiveFocus());
    }
    function hide() {
        shiftHeld = false;
        open = false;
        closeTimer.restart();
    }
    function toggle() {
        open ? hide() : show();
    }

    Timer {
        id: closeTimer
        interval: Math.max(1, Appearance.animNormal)
        onTriggered: root.mapped = false
    }

    Timer {
        id: confirmTimer
        interval: 4000
        onTriggered: root.armedCommand = ""
    }

    IpcHandler {
        target: "powermenu"
        function toggle(): void { OverlayState.togglePowerMenu(); }
        function open(): void { if (!root.open) OverlayState.togglePowerMenu(); }
        function close(): void { root.hide(); }
    }

    Process { id: notifyProc }
    Process { id: actionProc }

    function runAction(cmd, notifyTitle, notifyBody, confirm) {
        if (confirm && root.armedCommand !== cmd) {
            root.armedCommand = cmd;
            confirmTimer.restart();
            return;
        }
        root.armedCommand = "";
        notifyProc.command = ["notify-send", "-t", "2000", notifyTitle, notifyBody];
        notifyProc.running = true;
        actionProc.command = ["sh", "-c", cmd];
        actionProc.running = true;
        root.hide();
    }

    function activateReboot() {
        const normalCommand = "systemctl reboot";
        const firmwareCommand = "systemctl reboot --firmware-setup";
        let command = root.shiftHeld ? firmwareCommand : normalCommand;

        // Keep an explicitly armed firmware reboot visibly armed even if Shift
        // is released before the user confirms it.
        if (!root.shiftHeld && root.armedCommand === firmwareCommand)
            command = firmwareCommand;

        const firmware = command === firmwareCommand;
        runAction(
            command,
            firmware ? "Rebooting into UEFI" : "Rebooting",
            firmware ? "System restarting into firmware setup" : "System restarting",
            true
        );
    }

    function activateSelected() {
        switch (selected) {
        case 0: root.hide(); OverlayState.lock(); break;
        case 1: runAction("systemctl suspend", "Sleeping", "System suspending", false); break;
        case 2: runAction("systemctl hibernate", "Hibernating", "System hibernating", true); break;
        case 3: root.activateReboot(); break;
        case 4: runAction("systemctl poweroff", "Shutting down", "System powering off", true); break;
        case 5: runAction("loginctl terminate-user \"$USER\"", "Signing out", "Ending Hyprland session…", true); break;
        }
    }

    PanelWindow {
        id: win
        readonly property string focusedName: Hyprland.focusedMonitor?.name ?? ""
        screen: Quickshell.screens.find(s => s.name === focusedName) ?? Quickshell.screens[0]
        visible: root.mapped
        color: "transparent"
        exclusiveZone: 0
        WlrLayershell.namespace: "quickshell:powermenu"
        anchors { top: true; bottom: true; left: true; right: true }

        HyprlandFocusGrab {
            windows: [win]
            active: root.open
            onCleared: root.hide()
        }

        Rectangle {
            anchors.fill: parent
            color: Colors.scrim
            opacity: root.open ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Appearance.animFast; easing.type: Appearance.easingStandard } }
        }

        MouseArea {
            id: menuMouse
            anchors.fill: parent
            focus: root.open
            onClicked: root.hide()
            Keys.onPressed: event => {
                root.shiftHeld = event.key === Qt.Key_Shift || (event.modifiers & Qt.ShiftModifier) !== 0;
                if (event.key === Qt.Key_Shift) {
                    event.accepted = true;
                    return;
                } else if (event.key === Qt.Key_Left || event.key === Qt.Key_Up)
                    root.selected = (root.selected + 5) % 6;
                else if (event.key === Qt.Key_Right || event.key === Qt.Key_Down)
                    root.selected = (root.selected + 1) % 6;
                else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space)
                    root.activateSelected();
                else if (event.key >= Qt.Key_1 && event.key <= Qt.Key_6) {
                    root.selected = event.key - Qt.Key_1;
                    root.activateSelected();
                } else if (event.key === Qt.Key_Escape)
                    root.hide();
                else
                    return;
                event.accepted = true;
            }
            Keys.onReleased: event => {
                root.shiftHeld = event.key === Qt.Key_Shift
                    ? false
                    : (event.modifiers & Qt.ShiftModifier) !== 0;
                if (event.key === Qt.Key_Shift)
                    event.accepted = true;
            }

            GlassCard {
                id: card
                anchors.centerIn: parent
                width: 400
                height: 308
                cardRadius: Appearance.radiusLarge + 2
                surfaceOpacity: Appearance.panelOpacity
                borderColor: Colors.outlineStrong
                shadowRadius: Appearance.shadowRadiusLarge
                shadowOffset: Appearance.shadowOffsetLarge

                opacity: root.open ? 1 : 0
                transformOrigin: Item.Center
                scale: root.open ? 1 : 0.92

                Behavior on scale { NumberAnimation { duration: Appearance.animNormal; easing.type: Appearance.easingPop; easing.overshoot: 1.04 } }
                Behavior on opacity { NumberAnimation { duration: Appearance.animFast } }

                MouseArea { anchors.fill: parent }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 22
                    spacing: 14

                    ColumnLayout {
                        spacing: 3
                        Text {
                            text: "Power Menu"
                            color: Colors.foregroundColor
                            font.family: Appearance.fontFamily
                            font.pixelSize: Appearance.fontSizeTitle - 1
                            font.weight: Font.Bold
                        }
                        Text {
                            text: "Arrows or 1–6 choose · Enter activates · Esc closes"
                            color: Colors.textMuted
                            font.family: Appearance.fontFamily
                            font.pixelSize: Appearance.fontSizeSmall
                        }
                    }

                    GridLayout {
                        columns: 2
                        columnSpacing: 10
                        rowSpacing: 10
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        GlassButton {
                            Layout.fillWidth: true; Layout.fillHeight: true
                            icon: "󰌾"; text: "Lock"
                            accent: root.selected === 0
                            onClicked: { root.selected = 0; root.activateSelected() }
                        }
                        GlassButton {
                            Layout.fillWidth: true; Layout.fillHeight: true
                            icon: "󰤄"; text: "Sleep"
                            accent: root.selected === 1
                            onClicked: { root.selected = 1; root.activateSelected() }
                        }
                        GlassButton {
                            Layout.fillWidth: true; Layout.fillHeight: true
                            icon: "󰋊"
                            text: root.armedCommand === "systemctl hibernate" ? "Confirm?" : "Hibernate"
                            danger: root.armedCommand === "systemctl hibernate"
                            accent: root.selected === 2
                            onClicked: { root.selected = 2; root.activateSelected() }
                        }
                        GlassButton {
                            Layout.fillWidth: true; Layout.fillHeight: true
                            icon: "󰜉"
                            text: root.armedCommand === "systemctl reboot --firmware-setup"
                                ? "Confirm UEFI?"
                                : (root.armedCommand === "systemctl reboot"
                                    ? "Confirm?"
                                    : (root.shiftHeld ? "Reboot into UEFI" : "Reboot"))
                            danger: root.armedCommand === "systemctl reboot"
                                || root.armedCommand === "systemctl reboot --firmware-setup"
                            accent: root.selected === 3
                            onClicked: { root.selected = 3; root.activateSelected() }
                        }
                        GlassButton {
                            Layout.fillWidth: true; Layout.fillHeight: true
                            icon: "󰐥"
                            text: root.armedCommand === "systemctl poweroff" ? "Confirm?" : "Shutdown"
                            danger: root.armedCommand === "systemctl poweroff"
                            accent: root.selected === 4
                            onClicked: { root.selected = 4; root.activateSelected() }
                        }
                        GlassButton {
                            Layout.fillWidth: true; Layout.fillHeight: true
                            icon: "󰍃"
                            text: root.armedCommand === "loginctl terminate-user \"$USER\"" ? "Confirm?" : "Sign Out"
                            danger: root.armedCommand === "loginctl terminate-user \"$USER\""
                            accent: root.selected === 5
                            onClicked: { root.selected = 5; root.activateSelected() }
                        }
                    }
                }
            }
        }
    }
}
