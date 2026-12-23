import QtQuick
import QtQuick.Controls
import qs.config
import qs.services

// Bar network indicator backed by native Net singleton (zero nmcli polling).
// Left-click opens the bar-attached Wi-Fi panel; right-click toggles Wi-Fi.
Rectangle {
    id: root
    property bool compact: false
    property string screenName: ""
    signal openAppRequested(string appName)

    implicitWidth: label.implicitWidth + 12
    implicitHeight: 28
    radius: Appearance.radiusMedium
    color: mouse.containsMouse ? Colors.surfaceHover : "transparent"
    scale: mouse.pressed ? 0.92 : 1

    Behavior on color { ColorAnimation { duration: Appearance.animFast } }
    Behavior on scale { NumberAnimation { duration: Appearance.animInstant; easing.type: Appearance.easingStandard } }

    ToolTip.visible: mouse.containsMouse
    ToolTip.delay: 450
    ToolTip.text: Net.statusText

    Text {
        id: label
        anchors.centerIn: parent
        color: Net.connected ? Colors.textMain : (Net.wifiEnabled ? Colors.textMuted : Colors.textDim)
        font.family: Appearance.iconFont
        font.pixelSize: Appearance.iconSize
        text: root.compact ? Net.icon : `${Net.icon} ${Net.statusText}`
        Behavior on color { ColorAnimation { duration: Appearance.animFast } }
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
                Net.toggleWifi();
            else
                root.openAppRequested("wifi");
        }
    }
}
