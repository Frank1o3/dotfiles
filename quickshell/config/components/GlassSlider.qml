import QtQuick
import qs.config

Item {
    id: root
    property real from: 0
    property real to: 1
    property real value: 0
    property real stepSize: 0.05
    property string icon: ""
    property bool muted: false
    property bool enabled: true
    property color accentColor: Colors.accentColor
    property bool iconClickable: false
    property string labelText: ""

    signal moved(real value)
    signal iconClicked()
    signal draggingChanged(bool dragging)

    implicitHeight: 38
    opacity: root.enabled ? 1 : 0.45

    readonly property real ratio: {
        const range = Math.max(0.0001, to - from);
        return Math.max(0, Math.min(1, (value - from) / range));
    }
    readonly property color activeFill: root.muted ? Colors.surfaceHover : root.accentColor
    readonly property color onFill: root.muted ? Colors.textMuted : Colors.accentForeground

    // Outer pill track
    Rectangle {
        id: track
        anchors.fill: parent
        radius: height / 2
        color: sliderHover.hovered ? Colors.surfaceHover : Colors.surfaceSubtle
        border.width: 1
        border.color: sliderMouse.pressed || sliderHover.hovered ? Colors.outlineStrong : Colors.outline
        clip: true

        Behavior on color { ColorAnimation { duration: Appearance.animFast } }
        Behavior on border.color { ColorAnimation { duration: Appearance.animFast } }

        // Filled active progress
        Rectangle {
            id: fillBar
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: Math.max(track.height, parent.width * root.ratio)
            radius: track.radius
            color: root.activeFill
            opacity: root.muted ? 0.65 : (sliderHover.hovered || sliderMouse.pressed ? 0.96 : 0.88)

            Behavior on width {
                enabled: !sliderMouse.pressed
                NumberAnimation { duration: Appearance.animFast; easing.type: Appearance.easingStandard }
            }
            Behavior on color { ColorAnimation { duration: Appearance.animFast } }
            Behavior on opacity { NumberAnimation { duration: Appearance.animFast } }

            // Subtle trailing handle indicator when hovered/dragged
            Rectangle {
                anchors.right: parent.right
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                width: 3
                height: sliderMouse.pressed ? 16 : 12
                radius: 1.5
                color: root.onFill
                opacity: sliderHover.hovered || sliderMouse.pressed ? 0.55 : 0
                Behavior on opacity { NumberAnimation { duration: Appearance.animFast } }
                Behavior on height { NumberAnimation { duration: Appearance.animInstant; easing.type: Appearance.easingStandard } }
            }
        }

        // Icon inside track on left (optionally clickable, e.g. mute toggle)
        Item {
            id: iconHit
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: root.height
            z: 3
            visible: root.icon.length > 0

            Text {
                anchors.centerIn: parent
                text: root.icon
                color: root.ratio > 0.14 ? root.onFill : Colors.foregroundColor
                font.family: Appearance.iconFont
                font.pixelSize: Appearance.iconSize
                Behavior on color { ColorAnimation { duration: Appearance.animFast } }
            }

            MouseArea {
                anchors.fill: parent
                enabled: root.enabled && root.iconClickable
                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: root.iconClicked()
            }
        }

        // Optional inline label beside icon
        Text {
            visible: root.labelText.length > 0
            anchors.left: iconHit.visible ? iconHit.right : parent.left
            anchors.leftMargin: iconHit.visible ? 2 : 14
            anchors.verticalCenter: parent.verticalCenter
            text: root.labelText
            color: root.ratio > 0.35 ? root.onFill : Colors.textMuted
            font.family: Appearance.fontFamily
            font.pixelSize: Appearance.fontSizeSmall
            font.weight: Font.Medium
            z: 2
        }

        // Percentage readout on right
        Text {
            anchors.right: parent.right
            anchors.rightMargin: 13
            anchors.verticalCenter: parent.verticalCenter
            text: root.muted ? "Muted" : Math.round(root.ratio * 100) + "%"
            color: root.ratio > 0.84 ? root.onFill : Colors.foregroundColor
            font.family: Appearance.monoFont
            font.pixelSize: Appearance.fontSizeSmall
            font.weight: Font.DemiBold
            z: 2
            Behavior on color { ColorAnimation { duration: Appearance.animFast } }
        }

        MouseArea {
            id: sliderMouse
            anchors.fill: parent
            enabled: root.enabled
            cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            hoverEnabled: true

            onPressed: mouse => {
                root.draggingChanged(true);
                update(mouse.x);
            }
            onPositionChanged: mouse => {
                if (pressed) update(mouse.x);
            }
            onReleased: root.draggingChanged(false)
            onCanceled: root.draggingChanged(false)

            function update(x) {
                const r = Math.max(0, Math.min(1, x / Math.max(1, track.width)));
                const next = root.from + r * (root.to - root.from);
                root.value = next;
                root.moved(next);
            }
        }

        WheelHandler {
            enabled: root.enabled
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: event => {
                const step = (root.to - root.from) * root.stepSize;
                const delta = event.angleDelta.y > 0 ? step : -step;
                const next = Math.max(root.from, Math.min(root.to, root.value + delta));
                root.value = next;
                root.moved(next);
            }
        }

        HoverHandler { id: sliderHover }
    }
}
