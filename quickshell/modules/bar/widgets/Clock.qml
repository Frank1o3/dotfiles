import QtQuick
import Quickshell
import qs.config

// Native SystemClock-backed bar clock (zero subprocess polling).
// Left-click toggles the Control Center; right-click switches between time and date.
Rectangle {
    id: root
    property string screenName: ""
    property bool showDate: false

    SystemClock {
        id: sysClock
        precision: SystemClock.Minutes
    }

    implicitWidth: label.implicitWidth + 18
    implicitHeight: 28
    radius: 14
    color: mouse.containsMouse ? Colors.surfaceHover : "transparent"
    border.width: mouse.containsMouse ? 1 : 0
    border.color: Colors.outline
    scale: mouse.pressed ? 0.95 : 1

    Behavior on color { ColorAnimation { duration: Appearance.animFast } }
    Behavior on scale { NumberAnimation { duration: Appearance.animInstant; easing.type: Appearance.easingStandard } }

    Text {
        id: label
        anchors.centerIn: parent
        text: root.showDate
            ? Qt.formatDateTime(sysClock.date, "ddd, MMM d")
            : Qt.formatDateTime(sysClock.date, "hh:mm AP")
        color: Colors.textMain
        font.family: Appearance.fontFamily
        font.pixelSize: Appearance.fontSizeSmall + 1
        font.weight: Font.DemiBold
        font.letterSpacing: 0.2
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
                root.showDate = !root.showDate;
            else
                PanelState.toggle(root.screenName, "home");
        }
    }
}
