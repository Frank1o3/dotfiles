import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services

PanelWindow {
    id: win
    required property var screenData
    required property string widgetKey
    required property real defaultX
    required property real defaultY
    screen: screenData
    visible: true
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: `quickshell:widget-${widgetKey}`
    WlrLayershell.layer: WlrLayer.Top
    anchors { top: true; right: true; bottom: true; left: true }

    mask: Region { item: win.widgetKey === "launcher" ? launcherLoader.item : null }

    Item {
        id: widget
        x: win.defaultX * Math.max(0, win.width - width)
        y: win.defaultY * Math.max(0, win.height - height)
        width: content.implicitWidth
        height: content.implicitHeight

        Item {
            anchors.centerIn: parent
            width: content.implicitWidth
            height: content.implicitHeight
            ColumnLayout {
                id: content
                spacing: 8
                Loader { active: win.widgetKey === "clock"; sourceComponent: clockWidget }
                Loader { active: win.widgetKey === "stats"; sourceComponent: statsWidget }
                Loader { id: launcherLoader; active: win.widgetKey === "launcher"; sourceComponent: launcherWidget }
            }
        }

    }

    Component {
        id: clockWidget
        Column {
            spacing: 0
            SystemClock { id: hudClock; precision: SystemClock.Minutes }
            Text {
                text: Qt.formatDateTime(hudClock.date, "hh:mm")
                color: Colors.foregroundColor
                font.family: Appearance.fontFamily
                font.pixelSize: 52
                font.weight: Font.Light
            }
            Text {
                text: Qt.formatDateTime(hudClock.date, "ddd, MMM dd").toUpperCase()
                color: Colors.textMuted
                font.family: Appearance.monoFont
                font.pixelSize: 11
                font.letterSpacing: 4
            }
        }
    }

    Component {
        id: statsWidget
        Column {
            spacing: 12
            Repeater {
                model: [
                    { label: "CPU", value: `${SysMonitor.cpuUsage}%`, icon: "󰻠" },
                    { label: "RAM", value: `${SysMonitor.memoryUsage}%`, icon: "󰍛" },
                    { label: "DISK", value: `${SysMonitor.diskUsage}%`, icon: "󰋊" }
                ]
                delegate: Row {
                    required property var modelData
                    spacing: 12
                    Text { text: modelData.icon; color: Colors.foregroundColor; font.family: Appearance.iconFont; font.pixelSize: 20; anchors.verticalCenter: parent.verticalCenter }
                    Column {
                        width: 136
                        spacing: 3
                        Row {
                            width: parent.width
                            Text { text: modelData.label; color: Colors.foregroundColor; font.family: Appearance.monoFont; font.pixelSize: 10; font.letterSpacing: 2 }
                            Item { width: parent.width - 100; height: 1 }
                            Text { text: modelData.value; color: Colors.textMuted; font.family: Appearance.monoFont; font.pixelSize: 10 }
                        }
                        Rectangle {
                            width: parent.width; height: 3; radius: 1.5; color: Colors.surfaceRaised
                            Rectangle {
                                width: parent.width * Math.min(100, parseInt(modelData.value) || 0) / 100
                                height: parent.height
                                radius: 1.5
                                color: Colors.accentColor
                                Behavior on width { NumberAnimation { duration: Appearance.animSlow; easing.type: Appearance.easingEmphasized } }
                            }
                        }
                    }
                }
            }
        }
    }

    Component {
        id: launcherWidget
        Column {
            spacing: 4
            Repeater {
                model: [
                    { icon: "󰣇", action: "launcher" },
                    { icon: "", command: ["xdg-open", Quickshell.env("HOME")] },
                    { icon: "󰈹", command: ["firefox"] },
                    { icon: "󰆍", command: ["kitty"] },
                    { icon: "󰙯", command: ["discord"] },
                    { icon: "󰓇", command: ["spotify"] }
                ]
                delegate: Text {
                    required property var modelData
                    text: modelData.icon
                    color: mouse.containsMouse ? Colors.accentColor : Colors.foregroundColor
                    font.family: Appearance.iconFont
                    font.pixelSize: 23
                    Behavior on color { ColorAnimation { duration: Appearance.animFast } }
                    MouseArea {
                        id: mouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (modelData.action === "launcher") OverlayState.toggleLauncher();
                            else Quickshell.execDetached(modelData.command);
                        }
                    }
                }
            }
        }
    }
}
