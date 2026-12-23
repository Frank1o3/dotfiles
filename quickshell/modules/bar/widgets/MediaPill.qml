import QtQuick
import QtQuick.Layouts
import qs.config
import qs.config.components
import qs.services

Rectangle {
    id: root
    property string screenName: ""

    readonly property bool shown: Media.hasPlayer && Media.activePlaying
    visible: width > 0.5
    clip: true

    Layout.preferredWidth: shown ? Math.min(240, content.implicitWidth + 18) : 0
    Layout.preferredHeight: 28
    radius: 14
    color: mediaHover.hovered ? Colors.surfaceHover : Colors.surfaceSubtle
    border.width: 1
    border.color: mediaHover.hovered ? Colors.outlineStrong : Colors.outline
    opacity: shown ? 1 : 0

    Behavior on Layout.preferredWidth { NumberAnimation { duration: Appearance.animNormal; easing.type: Appearance.easingEmphasized } }
    Behavior on opacity { NumberAnimation { duration: Appearance.animFast; easing.type: Appearance.easingStandard } }
    Behavior on color { ColorAnimation { duration: Appearance.animFast } }
    Behavior on border.color { ColorAnimation { duration: Appearance.animFast } }

    RowLayout {
        id: content
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.leftMargin: 9
        spacing: 7

        Text {
            text: Media.activePlaying ? "󰏤" : "󰐊"
            color: Colors.accentColor
            font.family: Appearance.iconFont
            font.pixelSize: Appearance.iconSizeSmall
            scale: playMouse.pressed ? 0.85 : 1
            Behavior on scale { NumberAnimation { duration: Appearance.animInstant } }

            MouseArea {
                id: playMouse
                anchors.fill: parent
                anchors.margins: -6
                cursorShape: Qt.PointingHandCursor
                onClicked: Media.togglePlaying()
            }
        }

        Text {
            text: (Media.artist ? Media.artist + " – " : "") + (Media.title || Media.identity)
            color: Colors.textMain
            font.family: Appearance.fontFamily
            font.pixelSize: Appearance.fontSizeSmall + 1
            font.weight: Font.Medium
            elide: Text.ElideRight
            Layout.maximumWidth: 148

            MouseArea {
                anchors.fill: parent
                anchors.topMargin: -6
                anchors.bottomMargin: -6
                cursorShape: Qt.PointingHandCursor
                onClicked: PanelState.toggle(root.screenName, "audio")
            }
        }

        CavaVisualizer {
            barCount: 6
            maxHeight: 13
            barWidth: 2
            barColor: Colors.accentColor
        }
    }

    HoverHandler { id: mediaHover }
}
