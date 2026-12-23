import QtQuick
import QtQuick.Layouts
import qs.config
import qs.config.components

PanelCard {
    id: root
    property string icon: ""
    property string label: ""
    property real value: 0
    property real maximum: 100
    property string unit: "%"
    property color accent: Colors.accentColor

    readonly property real ratio: root.value < 0 ? 0 : Math.max(0, Math.min(1, root.value / Math.max(1, root.maximum)))

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 6

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Rectangle {
                Layout.preferredWidth: 28
                Layout.preferredHeight: 28
                radius: Appearance.radiusMedium
                color: Colors.alpha(root.accent, 0.14)
                Behavior on color { ColorAnimation { duration: Appearance.animFast } }

                Text {
                    anchors.centerIn: parent
                    text: root.icon
                    color: root.accent
                    font.family: Appearance.iconFont
                    font.pixelSize: Appearance.iconSize
                    Behavior on color { ColorAnimation { duration: Appearance.animFast } }
                }
            }

            Text {
                text: root.label
                color: Colors.textMuted
                font.family: Appearance.fontFamily
                font.pixelSize: Appearance.fontSizeSmall
                Layout.fillWidth: true
                elide: Text.ElideRight
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 3
            Text {
                text: root.value < 0 ? "N/A" : Number(root.value).toFixed(0)
                color: Colors.foregroundColor
                font.family: Appearance.fontFamily
                font.pixelSize: root.value < 0 ? 17 : 24
                font.weight: Font.Bold
            }
            Text {
                visible: root.value >= 0
                text: root.unit
                color: Colors.textMuted
                font.family: Appearance.fontFamily
                font.pixelSize: Appearance.fontSizeSmall
                Layout.alignment: Qt.AlignBottom
                Layout.bottomMargin: 3
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 5
            radius: 2.5
            color: Colors.surfaceRaised
            clip: true

            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: parent.width * root.ratio
                radius: parent.radius
                color: root.accent

                Behavior on width {
                    NumberAnimation { duration: Appearance.animSlow; easing.type: Appearance.easingEmphasized }
                }
                Behavior on color { ColorAnimation { duration: Appearance.animFast } }
            }
        }

        Item { Layout.fillHeight: true }
    }
}
