import QtQuick
import qs.config
import qs.services

// Unified interactive state overlay inspired by Caelestia's StateLayer,
// tuned for a calm dark glass aesthetic. Provides consistent hover, press,
// ripple feedback, focus ring, and disabled handling across all controls.
Item {
    id: root

    property real radius: Appearance.radiusMedium
    property color stateColor: Colors.foregroundColor
    property bool interactive: true
    property bool disabled: false
    property bool showFocusRing: false
    property bool rippleEnabled: true
    property alias hovered: mouse.containsMouse
    property alias pressed: mouse.pressed
    property int acceptedButtons: Qt.LeftButton

    signal clicked(var mouse)

    readonly property real targetOpacity: {
        if (disabled || !interactive) return 0;
        if (mouse.pressed) return 0.14;
        if (mouse.containsMouse) return 0.08;
        return 0;
    }

    // State tint layer
    Rectangle {
        id: overlay
        anchors.fill: parent
        radius: root.radius
        color: root.stateColor
        opacity: root.targetOpacity
        border.width: root.showFocusRing && !root.disabled ? 1 : 0
        border.color: Colors.accentOutline

        Behavior on opacity {
            NumberAnimation {
                duration: Appearance.animInstant
                easing.type: Appearance.easingStandard
            }
        }
    }

    // Expanding click ripple clipped to the control geometry
    Item {
        anchors.fill: parent
        clip: true
        visible: root.rippleEnabled && !GameMode.active

        Rectangle {
            id: ripple
            property real cx: 0
            property real cy: 0
            property real maxRadius: 0
            x: cx - width / 2
            y: cy - height / 2
            width: 0
            height: width
            radius: width / 2
            color: root.stateColor
            opacity: 0
        }

        ParallelAnimation {
            id: rippleAnim
            NumberAnimation {
                target: ripple
                property: "width"
                from: 8
                to: ripple.maxRadius * 2
                duration: Appearance.animSlow
                easing.type: Appearance.easingEmphasized
            }
            SequentialAnimation {
                NumberAnimation {
                    target: ripple
                    property: "opacity"
                    from: 0.18
                    to: 0.12
                    duration: Appearance.animFast
                }
                NumberAnimation {
                    target: ripple
                    property: "opacity"
                    to: 0
                    duration: Appearance.animNormal
                    easing.type: Appearance.easingStandard
                }
            }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        enabled: root.interactive && !root.disabled
        hoverEnabled: true
        acceptedButtons: root.acceptedButtons
        cursorShape: root.interactive && !root.disabled ? Qt.PointingHandCursor : Qt.ArrowCursor

        onPressed: event => {
            if (root.rippleEnabled && !GameMode.active) {
                ripple.cx = event.x;
                ripple.cy = event.y;
                const dx = Math.max(event.x, width - event.x);
                const dy = Math.max(event.y, height - event.y);
                ripple.maxRadius = Math.sqrt(dx * dx + dy * dy);
                rippleAnim.restart();
            }
        }

        onClicked: event => root.clicked(event)
    }
}
