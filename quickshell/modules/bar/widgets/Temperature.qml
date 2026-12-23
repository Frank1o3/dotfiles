import QtQuick
import qs.config
import qs.services

Rectangle {
    id: root
    readonly property int temp: SysMonitor.temperature

    visible: temp >= 0
    implicitWidth: label.implicitWidth + 12
    implicitHeight: 28
    radius: Appearance.radiusMedium
    color: "transparent"

    Text {
        id: label
        anchors.centerIn: parent
        color: root.temp >= 85 ? Colors.danger : (root.temp >= 70 ? Colors.warning : Colors.textMain)
        font.family: Appearance.iconFont
        font.pixelSize: Appearance.iconSize
        text: `󰔄 ${root.temp}°C`
        Behavior on color { ColorAnimation { duration: Appearance.animFast } }
    }
}
