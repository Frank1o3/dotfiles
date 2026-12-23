import QtQuick
import QtQuick.Controls
import Quickshell.Services.UPower
import qs.config

Rectangle {
    id: root
    property bool compact: false
    readonly property UPowerDevice bat: UPower.displayDevice
    readonly property int percent: Math.round((bat?.percentage ?? 0) * 100)
    readonly property bool charging: bat?.state === UPowerDeviceState.Charging

    readonly property string icon: {
        if (charging) return "󰂄";
        if (percent <= 10) return "󰁺";
        if (percent <= 25) return "󰁻";
        if (percent <= 45) return "󰁽";
        if (percent <= 65) return "󰁿";
        if (percent <= 85) return "󰂁";
        return "󰁹";
    }

    visible: bat?.isLaptopBattery ?? false
    implicitWidth: label.implicitWidth + 12
    implicitHeight: 28
    radius: Appearance.radiusMedium
    color: mouse.containsMouse ? Colors.surfaceHover : "transparent"

    Behavior on color { ColorAnimation { duration: Appearance.animFast } }

    ToolTip.visible: mouse.containsMouse
    ToolTip.delay: 450
    ToolTip.text: `${percent}% · ${charging ? "Charging" : "Discharging"}`

    Text {
        id: label
        anchors.centerIn: parent
        color: root.charging
            ? Colors.accentColor
            : (root.percent <= 15 ? Colors.danger : (root.percent <= 30 ? Colors.warning : Colors.textMain))
        font.family: Appearance.iconFont
        font.pixelSize: Appearance.iconSize
        text: root.compact ? root.icon : `${root.icon} ${root.percent}%`
        Behavior on color { ColorAnimation { duration: Appearance.animFast } }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        anchors.topMargin: -6
        anchors.bottomMargin: -6
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
    }
}
