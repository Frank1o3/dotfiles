import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland
import qs.config

RowLayout {
    id: root
    spacing: 7

    // App Launcher icon — triggers in-process OverlayState (no subprocess)
    Rectangle {
        id: launcherBtn
        Layout.preferredWidth: 28
        Layout.preferredHeight: 28
        radius: 14
        color: launcherMouse.containsMouse ? Colors.accentSurface : Colors.surfaceSubtle
        border.width: 1
        border.color: OverlayState.launcherMapped || launcherMouse.containsMouse
            ? Colors.accentOutline
            : Colors.outline
        scale: launcherMouse.pressed ? 0.9 : 1

        Behavior on color { ColorAnimation { duration: Appearance.animFast } }
        Behavior on border.color { ColorAnimation { duration: Appearance.animFast } }
        Behavior on scale { NumberAnimation { duration: Appearance.animInstant; easing.type: Appearance.easingStandard } }

        Text {
            anchors.centerIn: parent
            text: "󰮯"
            color: OverlayState.launcherMapped || launcherMouse.containsMouse
                ? Colors.accentColor
                : Colors.foregroundColor
            font.family: Appearance.iconFont
            font.pixelSize: Appearance.iconSize
            Behavior on color { ColorAnimation { duration: Appearance.animFast } }
        }

        MouseArea {
            id: launcherMouse
            anchors.fill: parent
            anchors.margins: -4
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: OverlayState.toggleLauncher()
        }
    }

    Repeater {
        model: Hyprland.workspaces.values

        delegate: Rectangle {
            id: ws
            required property var modelData
            readonly property bool active: Hyprland.focusedWorkspace?.id === modelData.id
            readonly property bool occupied: modelData.windows > 0
            readonly property bool hovered: wsMouse.containsMouse

            Layout.preferredWidth: active ? 30 : (hovered ? 22 : (occupied ? 18 : 10))
            Layout.preferredHeight: 20
            radius: 10
            color: active
                ? Colors.accentColor
                : (hovered ? Colors.surfaceHover : (occupied ? Colors.surfaceRaised : Colors.surfaceSubtle))
            border.width: 1
            border.color: active
                ? Colors.accentOutline
                : (hovered ? Colors.outlineStrong : Colors.outline)
            scale: wsMouse.pressed ? 0.92 : 1

            Behavior on Layout.preferredWidth {
                NumberAnimation { duration: Appearance.animNormal; easing.type: Appearance.easingEmphasized }
            }
            Behavior on color { ColorAnimation { duration: Appearance.animFast } }
            Behavior on border.color { ColorAnimation { duration: Appearance.animFast } }
            Behavior on scale { NumberAnimation { duration: Appearance.animInstant; easing.type: Appearance.easingStandard } }

            Text {
                anchors.centerIn: parent
                text: ws.modelData.id
                color: ws.active ? Colors.accentForeground : Colors.textMain
                font.family: Appearance.fontFamily
                font.pixelSize: Appearance.fontSizeSmall
                font.weight: Font.Bold
                opacity: ws.active || ws.hovered ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Appearance.animFast } }
            }

            MouseArea {
                id: wsMouse
                anchors.fill: parent
                anchors.leftMargin: -3
                anchors.rightMargin: -3
                anchors.topMargin: -6
                anchors.bottomMargin: -6
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                // Hyprland 0.55 evaluates dispatch requests as Lua. Build a
                // dispatcher expression instead of sending the legacy command.
                onClicked: Hyprland.dispatch(`hl.dsp.focus({workspace = ${ws.modelData.id}})`)
            }
        }
    }
}
