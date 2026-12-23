import QtQuick
import QtQuick.Controls
import qs.config
import qs.services

// Bar brightness control backed by shared Brightness singleton (no duplicate polling).
// Clicking opens its panel attached to the brightness control.
Rectangle {
    id: root
    property bool compact: false
    property string screenName: ""
    signal openAppRequested(string appName)

    visible: Brightness.available
    implicitWidth: label.implicitWidth + 12
    implicitHeight: 28
    radius: Appearance.radiusMedium
    color: mouse.containsMouse ? Colors.surfaceHover : "transparent"
    scale: mouse.pressed ? 0.92 : 1

    Behavior on color { ColorAnimation { duration: Appearance.animFast } }
    Behavior on scale { NumberAnimation { duration: Appearance.animInstant; easing.type: Appearance.easingStandard } }

    ToolTip.visible: mouse.containsMouse
    ToolTip.delay: 450
    ToolTip.text: `Brightness ${Brightness.percent}%`

    Text {
        id: label
        anchors.centerIn: parent
        text: root.compact ? Brightness.icon : `${Brightness.icon} ${Brightness.percent}%`
        color: Colors.textMain
        font.family: Appearance.iconFont
        font.pixelSize: Appearance.iconSize
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        anchors.topMargin: -6
        anchors.bottomMargin: -6
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.openAppRequested("displays")
        onWheel: wheel => Brightness.step(wheel.angleDelta.y > 0 ? 5 : -5)
    }
}
