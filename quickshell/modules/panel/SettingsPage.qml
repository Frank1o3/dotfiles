import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import qs.config
import qs.config.components
import qs.services

Item {
    id: root
    signal navigate(string page)

    ScrollView {
        id: settingsScroll
        anchors.fill: parent
        clip: true
        contentWidth: availableWidth

        ColumnLayout {
            width: settingsScroll.availableWidth
            spacing: 12

            // Behavior & Energy
            PanelCard {
                Layout.fillWidth: true
                implicitHeight: behaviorCol.implicitHeight + 30

                ColumnLayout {
                    id: behaviorCol
                    anchors.fill: parent
                    anchors.margins: 15
                    spacing: 12

                    SectionLabel { icon: "󰒓"; text: "Behavior & Energy" }

                    Text {
                        Layout.fillWidth: true
                        text: GameMode.active
                            ? "Game Mode is active. Shell transitions, shadows, and background sampling are paused."
                            : "Desktop motion and glass effects are tuned for low idle overhead. Caffeine keeps the display awake."
                        color: Colors.textMuted
                        font.family: Appearance.fontFamily
                        font.pixelSize: Appearance.fontSizeSmall
                        wrapMode: Text.Wrap
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        QuickToggle {
                            Layout.fillWidth: true
                            icon: "󰂛"
                            label: "Do Not Disturb"
                            subLabel: Notifications.dnd ? "Alerts muted" : "Alerts on"
                            active: Notifications.dnd
                            onClicked: Notifications.toggleDnd()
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
                            icon: "󰊴"
                            label: "Game Mode"
                            subLabel: GameMode.active ? "Performance" : "Automatic"
                            active: GameMode.active
                            onClicked: GameMode.toggleManual()
                        }
                    }

                    Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: Colors.divider }

                    Text {
                        text: "Bar layout"
                        color: Colors.foregroundColor
                        font.family: Appearance.fontFamily
                        font.pixelSize: Appearance.fontSizeSmall + 1
                        font.weight: Font.DemiBold
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        columns: 2
                        columnSpacing: 8
                        rowSpacing: 8
                        Repeater {
                            model: [
                                { key: "physical", label: "Physical" },
                                { key: "physical-autohide", label: "Physical · auto-hide" },
                                { key: "widget", label: "Floating widget" },
                                { key: "widget-autohide", label: "Widget · auto-hide" }
                            ]
                            delegate: GlassButton {
                                required property var modelData
                                Layout.fillWidth: true
                                text: modelData.label
                                accent: UserSettings.barMode === modelData.key
                                onClicked: UserSettings.barMode = modelData.key
                            }
                        }
                    }

                    Text {
                        text: "Launcher style"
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
                            text: "Floating widget"
                            accent: UserSettings.launcherMode === "widget"
                            onClicked: UserSettings.launcherMode = "widget"
                        }
                        GlassButton {
                            Layout.fillWidth: true
                            text: "Side panel"
                            accent: UserSettings.launcherMode === "physical"
                            onClicked: UserSettings.launcherMode = "physical"
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: UserSettings.launcherMode === "physical"
                            ? "Opens as a full-height left panel that reserves screen space."
                            : "Opens as a centered floating glass card."
                        color: Colors.textDim
                        font.family: Appearance.fontFamily
                        font.pixelSize: Appearance.fontSizeSmall
                        wrapMode: Text.Wrap
                    }

                    GlassButton {
                        Layout.fillWidth: true
                        icon: "󰩨"
                        text: UserSettings.layoutEditMode ? "Finish arranging elements" : "Arrange & resize shell elements"
                        accent: UserSettings.layoutEditMode
                        onClicked: UserSettings.layoutEditMode = !UserSettings.layoutEditMode
                    }
                }
            }

            // Desktop Shortcuts & External Tools
            PanelCard {
                Layout.fillWidth: true
                implicitHeight: toolsCol.implicitHeight + 30

                ColumnLayout {
                    id: toolsCol
                    anchors.fill: parent
                    anchors.margins: 15
                    spacing: 12

                    SectionLabel { icon: "󰀻"; text: "Tools & Shortcuts" }

                    GridLayout {
                        Layout.fillWidth: true
                        columns: 2
                        columnSpacing: 8
                        rowSpacing: 8

                        GlassButton {
                            Layout.fillWidth: true
                            icon: "󰤨"
                            text: "Network editor"
                            onClicked: Quickshell.execDetached(["nm-connection-editor"])
                        }
                        GlassButton {
                            Layout.fillWidth: true
                            icon: "󰍹"
                            text: "Qt appearance"
                            onClicked: Quickshell.execDetached(["qt6ct"])
                        }
                        GlassButton {
                            Layout.fillWidth: true
                            icon: "󰂯"
                            text: "Bluetooth devices"
                            onClicked: root.navigate("bluetooth")
                        }
                        GlassButton {
                            Layout.fillWidth: true
                            icon: "󰸉"
                            text: "Choose wallpaper"
                            onClicked: OverlayState.toggleWallpaper()
                        }
                        GlassButton {
                            Layout.fillWidth: true
                            icon: "󰌌"
                            text: "Keyboard shortcuts"
                            onClicked: OverlayState.toggleCheatsheet()
                        }
                        GlassButton {
                            Layout.fillWidth: true
                            icon: "󰌾"
                            text: "Lock session"
                            onClicked: OverlayState.lock()
                        }
                    }
                }
            }
        }
    }
}
