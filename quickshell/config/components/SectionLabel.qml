import QtQuick
import qs.config

Row {
    id: root
    property string icon: ""
    property string text: ""
    spacing: 7

    Text {
        visible: root.icon.length > 0
        anchors.verticalCenter: parent.verticalCenter
        text: root.icon
        color: Colors.accentColor
        font.family: Appearance.iconFont
        font.pixelSize: Appearance.iconSizeSmall
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: root.text
        color: Colors.textDim
        font.family: Appearance.fontFamily
        font.pixelSize: Appearance.fontSizeXSmall
        font.weight: Font.Bold
        font.capitalization: Font.AllUppercase
        font.letterSpacing: 0.9
    }
}
