import QtQuick
import qs.config
import qs.services

Rectangle {
    id: root
    readonly property int percent: SysMonitor.memoryUsage

    implicitWidth: label.implicitWidth + 12
    implicitHeight: 28
    radius: Appearance.radiusMedium
    color: "transparent"

    Text {
        id: label
        anchors.centerIn: parent
        color: root.percent >= 85 ? Colors.danger : (root.percent >= 70 ? Colors.warning : Colors.textMain)
        font.family: Appearance.iconFont
        font.pixelSize: Appearance.iconSize
        text: `󰘚 ${root.percent}%`
        Behavior on color { ColorAnimation { duration: Appearance.animFast } }
    }
}
