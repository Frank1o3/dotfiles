import QtQuick
import qs.config

Item {
    id: root
    property bool checked: false
    property bool enabled: true
    signal toggled(bool checked)
    activeFocusOnTab: enabled

    Keys.onReturnPressed: if (root.enabled) root.toggled(!root.checked)
    Keys.onEnterPressed: if (root.enabled) root.toggled(!root.checked)
    Keys.onSpacePressed: if (root.enabled) root.toggled(!root.checked)

    implicitWidth: 46
    implicitHeight: 26
    opacity: root.enabled ? 1 : 0.45

    Rectangle {
        id: track
        anchors.fill: parent
        radius: height / 2
        color: root.checked ? Colors.accentColor : (mouse.containsMouse ? Colors.surfaceHover : Colors.surfaceRaised)
        border.width: 1
        border.color: root.activeFocus ? Colors.accentOutline : (root.checked ? Colors.accentOutline : Colors.outlineStrong)

        Behavior on color { ColorAnimation { duration: Appearance.animFast } }
        Behavior on border.color { ColorAnimation { duration: Appearance.animFast } }
    }

    Rectangle {
        id: thumb
        readonly property real baseSize: parent.height - 8
        width: mouse.pressed ? baseSize + 5 : baseSize
        height: baseSize
        radius: height / 2
        color: root.checked ? Colors.accentForeground : Colors.foregroundColor
        y: 4
        x: root.checked ? parent.width - width - 4 : 4

        Behavior on width { NumberAnimation { duration: Appearance.animInstant; easing.type: Appearance.easingStandard } }
        Behavior on x { NumberAnimation { duration: Appearance.animFast; easing.type: Appearance.easingEmphasized } }
        Behavior on color { ColorAnimation { duration: Appearance.animFast } }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        enabled: root.enabled
        hoverEnabled: true
        cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.toggled(!root.checked)
    }
}
