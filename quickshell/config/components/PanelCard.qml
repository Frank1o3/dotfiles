import QtQuick
import qs.config

// Shared inner container card used across Control Center pages and overlays.
Rectangle {
    id: root

    property int padding: 14
    property bool highlighted: false
    property bool interactive: false

    radius: Appearance.radiusLarge
    color: highlighted ? Colors.accentSurface : Colors.surfaceSubtle
    border.width: 1
    border.color: highlighted ? Colors.accentOutline : Colors.outline

    Behavior on color { ColorAnimation { duration: Appearance.animFast } }
    Behavior on border.color { ColorAnimation { duration: Appearance.animFast } }
}
