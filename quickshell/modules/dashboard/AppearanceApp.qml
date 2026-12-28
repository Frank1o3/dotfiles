import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.config
import qs.config.components

Scope {
    id: root
    property bool applying: false
    property string applyError: ""

    function applyPalette() {
        if (!Colors.wallpaper || root.applying)
            return;
        root.applying = true;
        root.applyError = "";
        paletteProcess.running = true;
    }

    IpcHandler {
        target: "appearance"
        function toggle(): void { OverlayState.toggleAppearance(); }
        function open(): void { AppearanceState.show(); }
        function close(): void { AppearanceState.hide(); }
    }

    Process {
        id: paletteProcess
        command: ["sh", `${Quickshell.shellDir}/scripts/apply-palette.sh`, Colors.wallpaper]
        onExited: exitCode => {
            root.applying = false;
            if (exitCode !== 0)
                root.applyError = "Palette generation failed. Check Wallust and Quickshell logs.";
        }
    }

    Connections {
        target: OverlayState
        function onAppearanceToggleRequested() { AppearanceState.toggle(); }
        function onAppearanceCloseRequested() { AppearanceState.hide(); }
    }

    FloatingWindow {
        id: win
        title: "Veyra Appearance"
        visible: AppearanceState.visible
        implicitWidth: 680
        implicitHeight: 560
        minimumSize: Qt.size(580, 500)
        color: "transparent"
        surfaceFormat.opaque: false

        Shortcut {
            sequences: ["Escape"]
            onActivated: AppearanceState.hide()
        }

        onClosed: {
            AppearanceState.hide();
        }

        GlassCard {
            anchors.fill: parent
            anchors.margins: 12
            cardRadius: Appearance.radiusXLarge
            surfaceOpacity: Appearance.panelOpacity
            borderColor: Colors.outlineStrong
            shadowRadius: Appearance.shadowRadiusLarge
            shadowOffset: Appearance.shadowOffsetMedium
            showHighlight: false

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 24
                spacing: 18

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 14

                    Rectangle {
                        Layout.preferredWidth: 46
                        Layout.preferredHeight: 46
                        radius: Appearance.radiusLarge
                        color: Colors.accentSurface
                        border.width: 1
                        border.color: Colors.accentOutline
                        Text {
                            anchors.centerIn: parent
                            text: "󰏘"
                            color: Colors.accentColor
                            font.family: Appearance.iconFont
                            font.pixelSize: 23
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Text {
                            text: "Appearance"
                            color: Colors.foregroundColor
                            font.family: Appearance.fontFamily
                            font.pixelSize: Appearance.fontSizeTitle + 2
                            font.weight: Font.Bold
                        }
                        Text {
                            text: "Wallpaper, color scheme, and generated palette"
                            color: Colors.textMuted
                            font.family: Appearance.fontFamily
                            font.pixelSize: Appearance.fontSizeSmall + 1
                        }
                    }
                }

                PanelCard {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 132

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 14

                        Rectangle {
                            Layout.preferredWidth: 150
                            Layout.fillHeight: true
                            radius: Appearance.radiusMedium
                            color: Colors.surfaceRaised
                            clip: true

                            Image {
                                anchors.fill: parent
                                source: Colors.wallpaper ? `file://${Colors.wallpaper}` : ""
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                            }

                            Text {
                                anchors.centerIn: parent
                                visible: !Colors.wallpaper
                                text: "󰸉"
                                color: Colors.textDim
                                font.family: Appearance.iconFont
                                font.pixelSize: 30
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            SectionLabel { icon: "󰸉"; text: "Wallpaper" }
                            Text {
                                Layout.fillWidth: true
                                text: Colors.wallpaper ? Colors.wallpaper.split("/").pop() : "Choose an image to build the desktop palette."
                                color: Colors.textMuted
                                font.family: Appearance.fontFamily
                                font.pixelSize: Appearance.fontSizeSmall
                                elide: Text.ElideMiddle
                            }

                            GlassButton {
                                text: "Choose Wallpaper"
                                icon: "󰸉"
                                accent: true
                                onClicked: {
                                    AppearanceState.hide();
                                    OverlayState.toggleWallpaper();
                                }
                            }
                        }
                    }
                }

                PanelCard {
                    Layout.fillWidth: true
                    implicitHeight: schemeColumn.implicitHeight + 28

                    ColumnLayout {
                        id: schemeColumn
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 10

                        SectionLabel { icon: "󰏘"; text: "Color Scheme" }
                        Text {
                            text: "Choose how the generated colors are arranged for the desktop."
                            color: Colors.textMuted
                            font.family: Appearance.fontFamily
                            font.pixelSize: Appearance.fontSizeSmall
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            GlassButton {
                                Layout.fillWidth: true
                                text: "Dark"
                                icon: "󰔎"
                                accent: UserSettings.wallustStyle === "dark"
                                onClicked: UserSettings.wallustStyle = "dark"
                            }
                            GlassButton {
                                Layout.fillWidth: true
                                text: "Light"
                                icon: "󰖨"
                                accent: UserSettings.wallustStyle === "light"
                                onClicked: UserSettings.wallustStyle = "light"
                            }
                        }

                        Text {
                            text: "Color extraction"
                            color: Colors.foregroundColor
                            font.family: Appearance.fontFamily
                            font.pixelSize: Appearance.fontSizeSmall + 1
                            font.weight: Font.DemiBold
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            GlassButton {
                                Layout.fillWidth: true
                                text: "Salience"
                                accent: UserSettings.wallustExtraction === "salience"
                                onClicked: UserSettings.wallustExtraction = "salience"
                            }
                            GlassButton {
                                Layout.fillWidth: true
                                text: "ANSI"
                                accent: UserSettings.wallustExtraction === "ansi"
                                onClicked: UserSettings.wallustExtraction = "ansi"
                            }
                            GlassButton {
                                Layout.fillWidth: true
                                text: "K-means"
                                accent: UserSettings.wallustExtraction === "kmeans"
                                onClicked: UserSettings.wallustExtraction = "kmeans"
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Text {
                        Layout.fillWidth: true
                        text: root.applying ? "Generating colors…" : (root.applyError || (Colors.wallpaper ? "Colors update across the shell and supported apps." : "Choose a wallpaper before generating a palette."))
                        color: root.applyError ? Colors.danger : Colors.textDim
                        font.family: Appearance.fontFamily
                        font.pixelSize: Appearance.fontSizeSmall
                        wrapMode: Text.Wrap
                    }

                    GlassButton {
                        icon: "󰑐"
                        text: root.applying ? "Applying…" : "Apply Palette"
                        accent: true
                        enabled: !root.applying && !!Colors.wallpaper
                        onClicked: root.applyPalette()
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 5
                    Repeater {
                        model: Colors.palette
                        delegate: Rectangle {
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.preferredHeight: 20
                            radius: 4
                            color: modelData
                            border.width: 1
                            border.color: Colors.outline
                        }
                    }
                }
            }
        }
    }
}
