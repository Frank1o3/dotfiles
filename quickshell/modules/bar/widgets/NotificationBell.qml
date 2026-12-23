import QtQuick
import QtQuick.Controls
import qs.config
import qs.services

Rectangle {
    id: root
    implicitWidth: 30
    implicitHeight: 28
    radius: Appearance.radiusMedium
    color: (root.panelOpen && PanelState.pageFor(root.screenName) === "notifications")
        ? Colors.accentSurface
        : (mouse.containsMouse ? Colors.surfaceHover : "transparent")
    border.width: (root.panelOpen && PanelState.pageFor(root.screenName) === "notifications") ? 1 : 0
    border.color: Colors.accentOutline
    scale: mouse.pressed ? 0.92 : 1

    property bool panelOpen: false
    property string screenName: ""
    signal togglePanel()
    signal toggleDnd()

    Behavior on color { ColorAnimation { duration: Appearance.animFast } }
    Behavior on scale { NumberAnimation { duration: Appearance.animInstant; easing.type: Appearance.easingStandard } }

    ToolTip.visible: mouse.containsMouse
    ToolTip.delay: 450
    ToolTip.text: Notifications.dnd
        ? "Notifications muted (right-click to enable)"
        : (Notifications.count > 0 ? `${Notifications.count} unread notifications` : "No unread notifications")

    Text {
        id: icon
        anchors.centerIn: parent
        color: Notifications.dnd
            ? Colors.textDim
            : ((root.panelOpen && PanelState.pageFor(root.screenName) === "notifications") ? Colors.accentColor : Colors.textMain)
        font.family: Appearance.iconFont
        font.pixelSize: Appearance.iconSize
        text: Notifications.dnd ? "󰂛" : "󰂚"
        Behavior on color { ColorAnimation { duration: Appearance.animFast } }
    }

    Rectangle {
        id: badge
        readonly property bool shown: Notifications.count > 0 && !Notifications.dnd
        width: 14
        height: 14
        radius: 7
        color: Colors.danger
        anchors.top: icon.top
        anchors.right: icon.right
        anchors.topMargin: -4
        anchors.rightMargin: -6
        scale: shown ? 1 : 0
        opacity: shown ? 1 : 0
        Behavior on scale { NumberAnimation { duration: Appearance.animNormal; easing.type: Appearance.easingPop } }
        Behavior on opacity { NumberAnimation { duration: Appearance.animFast } }

        Text {
            anchors.centerIn: parent
            text: Notifications.count > 9 ? "9+" : Notifications.count
            color: Colors.backgroundColor
            font.family: Appearance.fontFamily
            font.pixelSize: 9
            font.bold: true
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        anchors.topMargin: -6
        anchors.bottomMargin: -6
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: event => {
            if (event.button === Qt.RightButton)
                root.toggleDnd();
            else
                root.togglePanel();
        }
    }
}
