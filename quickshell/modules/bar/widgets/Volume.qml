import QtQuick
import QtQuick.Controls
import qs.config
import qs.services

// Bar volume control backed by shared Audio singleton.
// Left-click opens Audio page, right-click toggles mute, wheel adjusts volume.
Rectangle {
    id: root
    property bool compact: false
    property string screenName: ""

    implicitWidth: label.implicitWidth + 12
    implicitHeight: 28
    radius: Appearance.radiusMedium
    color: mouse.containsMouse ? Colors.surfaceHover : "transparent"
    scale: mouse.pressed ? 0.92 : 1

    Behavior on color { ColorAnimation { duration: Appearance.animFast } }
    Behavior on scale { NumberAnimation { duration: Appearance.animInstant; easing.type: Appearance.easingStandard } }

    ToolTip.visible: mouse.containsMouse
    ToolTip.delay: 450
    ToolTip.text: Audio.hasSink
        ? (Audio.muted ? `Muted · ${Audio.volumePercent}%` : `Volume ${Audio.volumePercent}%`)
        : "No audio output"

    Text {
        id: label
        anchors.centerIn: parent
        text: root.compact ? Audio.volumeIcon : `${Audio.volumeIcon} ${Audio.volumePercent}%`
        color: !Audio.hasSink || Audio.muted ? Colors.textDim : Colors.textMain
        font.family: Appearance.iconFont
        font.pixelSize: Appearance.iconSize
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
                Audio.toggleMute();
            else
                PanelState.toggle(root.screenName, "media");
        }
        onWheel: wheel => {
            const delta = wheel.angleDelta.y > 0 ? 0.05 : -0.05;
            Audio.stepVolume(delta);
        }
    }
}
