import QtQuick
import qs.config
import qs.services

Rectangle {
    id: root
    readonly property int usage: SysMonitor.cpuUsage

    implicitWidth: label.implicitWidth + 12
    implicitHeight: 28
    radius: Appearance.radiusMedium
    color: "transparent"

    Text {
        id: label
        anchors.centerIn: parent
        color: root.usage >= 85 ? Colors.danger : (root.usage >= 60 ? Colors.warning : Colors.textMain)
        font.family: Appearance.iconFont
        font.pixelSize: Appearance.iconSize
        text: `󰍛 ${root.usage}%`
        Behavior on color { ColorAnimation { duration: Appearance.animFast } }
    }
}
