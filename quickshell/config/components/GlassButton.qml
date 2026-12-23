import QtQuick
import qs.config

Item {
    id: root
    signal clicked
    property string text: ""
    property string icon: ""
    property bool accent: false
    property bool danger: false
    property bool enabled: true
    activeFocusOnTab: enabled

    Keys.onReturnPressed: if (root.enabled) root.clicked()
    Keys.onEnterPressed: if (root.enabled) root.clicked()
    Keys.onSpacePressed: if (root.enabled) root.clicked()

    implicitWidth: contentRow.implicitWidth + 28
    implicitHeight: Appearance.controlHeight
    opacity: root.enabled ? 1 : 0.45

    readonly property color fillColor: {
        if (root.danger) return root.accent ? Colors.danger : Colors.dangerSurface;
        if (root.accent) return Colors.accentColor;
        return Colors.surfaceSubtle;
    }

    readonly property color contentColor: {
        if (root.danger) return root.accent ? Colors.accentForeground : Colors.danger;
        if (root.accent) return Colors.accentForeground;
        return Colors.foregroundColor;
    }

    scale: stateLayer.pressed ? 0.96 : 1
    Behavior on scale { NumberAnimation { duration: Appearance.animInstant; easing.type: Appearance.easingStandard } }

    Rectangle {
        id: surface
        anchors.fill: parent
        radius: Appearance.radiusMedium
        color: root.fillColor
        border.width: 1
        border.color: root.activeFocus
            ? Colors.accentOutline
            : (root.danger ? Colors.alpha(Colors.danger, 0.36) : (root.accent ? Colors.accentOutline : Colors.outline))

        Behavior on color { ColorAnimation { duration: Appearance.animFast } }
        Behavior on border.color { ColorAnimation { duration: Appearance.animFast } }

        Row {
            id: contentRow
            anchors.centerIn: parent
            spacing: 7

            Text {
                visible: root.icon.length > 0
                anchors.verticalCenter: parent.verticalCenter
                text: root.icon
                color: root.contentColor
                font.family: Appearance.iconFont
                font.pixelSize: Appearance.iconSizeSmall + 1
                Behavior on color { ColorAnimation { duration: Appearance.animFast } }
            }
            Text {
                id: label
                visible: root.text.length > 0
                anchors.verticalCenter: parent.verticalCenter
                text: root.text
                color: root.contentColor
                font.family: Appearance.fontFamily
                font.pixelSize: Appearance.fontSizeSmall + 1
                font.weight: Font.DemiBold
                Behavior on color { ColorAnimation { duration: Appearance.animFast } }
            }
        }

        StateLayer {
            id: stateLayer
            anchors.fill: parent
            radius: surface.radius
            stateColor: root.accent ? Colors.accentForeground : (root.danger ? Colors.danger : Colors.foregroundColor)
            disabled: !root.enabled
            showFocusRing: root.activeFocus
            onClicked: root.clicked()
        }
    }
}
