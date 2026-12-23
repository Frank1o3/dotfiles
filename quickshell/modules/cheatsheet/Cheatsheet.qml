import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Io
import qs.config
import qs.config.components

Scope {
    id: root

    property bool open: false
    property bool mapped: false
    property string query: ""

    onMappedChanged: OverlayState.cheatsheetMapped = mapped

    Connections {
        target: OverlayState
        function onCheatsheetToggleRequested() { root.toggle(); }
        function onCheatsheetCloseRequested() { root.hide(); }
    }

    readonly property var allSections: [
        { name: "Launch & search", icon: "󰍉", binds: [
            { keys: ["Super", "A / D / Space"], desc: "Open application launcher" },
            { keys: ["Super", "Q / Enter"], desc: "Open terminal" },
            { keys: ["Super", "E"], desc: "Open files" },
            { keys: ["Super", "I"], desc: "Open IDE" },
            { keys: ["Super", "B"], desc: "Open browser" },
            { keys: ["Super", "G"], desc: "Open games" },
            { keys: ["Super", "M"], desc: "Open emoji picker" },
            { keys: ["Super", "/"], desc: "Open this cheatsheet" }
        ] },
        { name: "Windows", icon: "󱂬", binds: [
            { keys: ["Super", "Arrows"], desc: "Focus a neighboring window" },
            { keys: ["Super", "H / K / L"], desc: "Focus left / up / right" },
            { keys: ["Super", "J"], desc: "Toggle split direction" },
            { keys: ["Super", "Shift", "H / J / K / L"], desc: "Move window left / down / up / right" },
            { keys: ["Super", "Shift", "Q"], desc: "Close active window" },
            { keys: ["Super", "F"], desc: "Toggle fullscreen" },
            { keys: ["Super", "Shift", "F"], desc: "Toggle floating" },
            { keys: ["Super", "P"], desc: "Toggle pseudo-tile" }
        ] },
        { name: "Workspaces", icon: "󰕮", binds: [
            { keys: ["Super", "0–9"], desc: "Switch to workspace" },
            { keys: ["Super", "Shift", "0–9"], desc: "Move window to workspace" },
            { keys: ["Super", "S"], desc: "Toggle scratch workspace" },
            { keys: ["Super", "Shift", "S"], desc: "Send window to scratch workspace" },
            { keys: ["Super", "Wheel"], desc: "Switch workspace" }
        ] },
        { name: "Desktop & session", icon: "󰒓", binds: [
            { keys: ["Super", "W"], desc: "Choose wallpaper" },
            { keys: ["Super", "Shift", "W"], desc: "Arrange and resize shell widgets" },
            { keys: ["Super", "N"], desc: "Toggle control center" },
            { keys: ["Super", "Shift", "E"], desc: "Open power menu" },
            { keys: ["Arrows / 1–6"], desc: "Choose a power action; Enter runs it" },
            { keys: ["Super", "Shift", "R"], desc: "Reload Hyprland" },
            { keys: ["Super", "Ctrl", "L"], desc: "Lock session" },
            { keys: ["Print"], desc: "Copy selected area screenshot" },
            { keys: ["Super", "Print"], desc: "Copy active window screenshot" }
        ] },
        { name: "Media & hardware", icon: "󰕾", binds: [
            { keys: ["Volume keys"], desc: "Adjust or mute audio" },
            { keys: ["Scroll Lock"], desc: "Toggle audio output" },
            { keys: ["Brightness keys"], desc: "Adjust screen brightness" },
            { keys: ["Media keys"], desc: "Control playback" },
            { keys: ["Super", "Home / End"], desc: "Previous / next track" },
            { keys: ["Super", "PgUp / PgDn"], desc: "Play / stop playback" },
            { keys: ["Super", "Mouse 1 / 2"], desc: "Move / resize window" }
        ] }
    ]

    readonly property var sections: {
        const q = query.trim().toLowerCase();
        if (!q) return allSections;
        return allSections.map(section => ({
            name: section.name,
            icon: section.icon,
            binds: section.binds.filter(bind => (bind.keys.join(" ") + " " + bind.desc).toLowerCase().includes(q))
        })).filter(section => section.binds.length > 0);
    }

    function show() {
        closeTimer.stop();
        query = "";
        search.text = "";
        mapped = true;
        open = true;
        Qt.callLater(() => search.forceActiveFocus());
    }
    function hide() {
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

    IpcHandler {
        target: "cheatsheet"
        function toggle(): void { OverlayState.toggleCheatsheet(); }
        function open(): void { if (!root.open) OverlayState.toggleCheatsheet(); }
        function close(): void { root.hide(); }
    }

    PanelWindow {
        id: win
        readonly property string focusedName: Hyprland.focusedMonitor?.name ?? ""
        screen: Quickshell.screens.find(s => s.name === focusedName) ?? Quickshell.screens[0]
        visible: root.mapped
        color: "transparent"
        exclusiveZone: 0
        WlrLayershell.namespace: "quickshell:cheatsheet"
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
            anchors.fill: parent
            focus: root.open
            onClicked: root.hide()
            Keys.onEscapePressed: root.hide()

            GlassCard {
                id: card
                anchors.centerIn: parent
                width: Math.min(1080, parent.width - 48)
                height: Math.min(780, parent.height - 56)
                cardRadius: Appearance.radiusXLarge
                surfaceOpacity: Appearance.panelOpacity
                shadowRadius: Appearance.shadowRadiusLarge
                shadowOffset: Appearance.shadowOffsetLarge
                borderColor: Colors.outlineStrong
                opacity: root.open ? 1 : 0
                scale: root.open ? 1 : 0.96
                Behavior on opacity { NumberAnimation { duration: Appearance.animFast; easing.type: Appearance.easingStandard } }
                Behavior on scale { NumberAnimation { duration: Appearance.animNormal; easing.type: Appearance.easingEmphasized } }

                MouseArea { anchors.fill: parent }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 24
                    spacing: 16

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 14

                        ColumnLayout {
                            spacing: 2
                            Text {
                                text: "Keyboard shortcuts"
                                color: Colors.foregroundColor
                                font.family: Appearance.fontFamily
                                font.pixelSize: Appearance.fontSizeTitle + 1
                                font.weight: Font.Bold
                            }
                            Text {
                                text: "A quick guide to the keys used across Hyprland & Quickshell"
                                color: Colors.textMuted
                                font.family: Appearance.fontFamily
                                font.pixelSize: Appearance.fontSizeSmall
                            }
                        }

                        Item { Layout.fillWidth: true }

                        GlassSearchField {
                            id: search
                            Layout.preferredWidth: 290
                            Layout.preferredHeight: 40
                            placeholderText: "Filter shortcuts…"
                            onTextChanged: root.query = text
                            Keys.onEscapePressed: root.hide()
                        }

                        GlassButton { text: "Esc"; onClicked: root.hide() }
                    }

                    Flickable {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        contentWidth: width
                        contentHeight: cards.implicitHeight
                        clip: true

                        GridLayout {
                            id: cards
                            width: parent.width
                            columns: width >= 800 ? 2 : 1
                            columnSpacing: 14
                            rowSpacing: 14

                            Repeater {
                                model: root.sections
                                PanelCard {
                                    id: sectionCard
                                    required property var modelData
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: sectionContent.implicitHeight + 28

                                    ColumnLayout {
                                        id: sectionContent
                                        anchors.fill: parent
                                        anchors.margins: 14
                                        spacing: 9

                                        SectionLabel {
                                            icon: sectionCard.modelData.icon
                                            text: sectionCard.modelData.name
                                        }

                                        Repeater {
                                            model: sectionCard.modelData.binds
                                            RowLayout {
                                                id: bindRow
                                                required property var modelData
                                                Layout.fillWidth: true
                                                spacing: 10

                                                Flow {
                                                    Layout.preferredWidth: 196
                                                    spacing: 4
                                                    Repeater {
                                                        model: bindRow.modelData.keys
                                                        Rectangle {
                                                            required property string modelData
                                                            implicitWidth: keyText.implicitWidth + 12
                                                            implicitHeight: 24
                                                            radius: Appearance.radiusSmall
                                                            color: Colors.surfaceRaised
                                                            border.width: 1
                                                            border.color: Colors.outlineStrong
                                                            Text {
                                                                id: keyText
                                                                anchors.centerIn: parent
                                                                text: modelData
                                                                color: Colors.foregroundColor
                                                                font.family: Appearance.monoFont
                                                                font.pixelSize: Appearance.fontSizeXSmall
                                                                font.weight: Font.Medium
                                                            }
                                                        }
                                                    }
                                                }

                                                Text {
                                                    Layout.fillWidth: true
                                                    text: bindRow.modelData.desc
                                                    color: Colors.textMuted
                                                    font.family: Appearance.fontFamily
                                                    font.pixelSize: Appearance.fontSizeSmall
                                                    wrapMode: Text.Wrap
                                                    horizontalAlignment: Text.AlignRight
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: root.sections.length === 0
                            text: "No matching shortcuts"
                            color: Colors.textDim
                            font.family: Appearance.fontFamily
                            font.pixelSize: Appearance.fontSize
                        }
                    }
                }
            }
        }
    }
}
