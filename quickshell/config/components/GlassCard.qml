import QtQuick
import QtQuick.Effects
import qs.config
import qs.services

// Layered glass surface using Qt 6 native MultiEffect shadows (lighter than
// Qt5Compat DropShadow) and a subtle top specular rim highlight.
Item {
    id: root

    default property alias content: inner.data

    property int cardRadius: Appearance.radius
    property real surfaceOpacity: Appearance.surfaceOpacity
    property color surfaceColor: Colors.surface
    property color borderColor: Colors.outline
    property real borderWidth: 1
    property int shadowRadius: Appearance.shadowRadiusMedium
    property real shadowBlur: shadowRadius <= Appearance.shadowRadiusSmall
        ? Appearance.shadowBlurSmall
        : (shadowRadius >= Appearance.shadowRadiusLarge ? Appearance.shadowBlurLarge : Appearance.shadowBlurMedium)
    property int shadowOffset: Appearance.shadowOffsetMedium
    property bool showHighlight: true

    property int topLeftRadius: cardRadius
    property int topRightRadius: cardRadius
    property int bottomLeftRadius: cardRadius
    property int bottomRightRadius: cardRadius

    // Shadow source rendered behind the translucent surface
    Rectangle {
        id: shadowSource
        anchors.fill: parent
        topLeftRadius: root.topLeftRadius
        topRightRadius: root.topRightRadius
        bottomLeftRadius: root.bottomLeftRadius
        bottomRightRadius: root.bottomRightRadius
        color: "#000000"
        visible: false
    }

    MultiEffect {
        anchors.fill: shadowSource
        source: shadowSource
        visible: !GameMode.active && root.shadowRadius > 0
        shadowEnabled: visible
        shadowColor: Appearance.shadowColorAmbient
        shadowBlur: root.shadowBlur
        shadowVerticalOffset: root.shadowOffset
        shadowHorizontalOffset: 0
        autoPaddingEnabled: true
    }

    // Palette-derived frosted base surface
    Rectangle {
        id: surfaceRect
        anchors.fill: parent
        topLeftRadius: root.topLeftRadius
        topRightRadius: root.topRightRadius
        bottomLeftRadius: root.bottomLeftRadius
        bottomRightRadius: root.bottomRightRadius
        color: root.surfaceColor
        opacity: GameMode.active ? 1 : root.surfaceOpacity
        border.width: root.borderWidth
        border.color: root.borderColor

        Behavior on border.color { ColorAnimation { duration: Appearance.animFast } }

        // Crisp 1px top inner specular edge for layered glass depth
        Rectangle {
            visible: root.showHighlight && !GameMode.active && root.height >= 24
            anchors.top: parent.top
            anchors.topMargin: Math.max(1, root.borderWidth)
            anchors.left: parent.left
            anchors.leftMargin: Math.max(8, root.topLeftRadius * 0.75)
            anchors.right: parent.right
            anchors.rightMargin: Math.max(8, root.topRightRadius * 0.75)
            height: 1
            color: Colors.glassHighlight
        }
    }

    Item {
        id: inner
        anchors.fill: parent
    }
}
