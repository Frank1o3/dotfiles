pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Wallpaper-driven semantic palette singleton.
// All shell surfaces, interactive states, and status indicators derive from
// this single source so changing wallpapers updates the whole desktop coherently.
Singleton {
    id: root

    readonly property string wallpaper: adapter.wallpaper
    readonly property string background: adapter.background
    readonly property string foreground: adapter.foreground
    readonly property string cursor: adapter.cursor
    readonly property var palette: adapter.colors

    readonly property color backgroundColor: adapter.background
    readonly property color foregroundColor: adapter.foreground

    // Core accent & semantic colors
    readonly property color accentColor: color(4)
    readonly property color accent: accentColor
    readonly property color accentHover: Qt.lighter(accentColor, 1.12)
    readonly property color accentSurface: Qt.rgba(accentColor.r, accentColor.g, accentColor.b, 0.15)
    readonly property color accentOutline: Qt.rgba(accentColor.r, accentColor.g, accentColor.b, 0.38)

    // Choose high-contrast foreground for text/icons placed directly on accent fills.
    readonly property real accentLuminance: 0.2126 * accentColor.r + 0.7152 * accentColor.g + 0.0722 * accentColor.b
    readonly property color accentForeground: accentLuminance > 0.52 ? "#0d1016" : "#f5f7ff"

    readonly property color danger: "#f38ba8"
    readonly property color dangerSurface: Qt.rgba(danger.r, danger.g, danger.b, 0.15)
    readonly property color warning: "#f9e2af"
    readonly property color success: "#a6e3a1"
    readonly property color info: color(6)

    // Layered neutral glass surfaces derived from the wallpaper background
    readonly property color surface: Qt.rgba(backgroundColor.r * 0.74, backgroundColor.g * 0.74, backgroundColor.b * 0.74, 1)
    readonly property color surfaceRaised: Qt.rgba(backgroundColor.r * 0.94, backgroundColor.g * 0.94, backgroundColor.b * 0.94, 1)
    readonly property color surfaceSubtle: Qt.rgba(foregroundColor.r, foregroundColor.g, foregroundColor.b, 0.055)
    readonly property color surfaceHover: Qt.rgba(foregroundColor.r, foregroundColor.g, foregroundColor.b, 0.10)
    readonly property color surfacePressed: Qt.rgba(foregroundColor.r, foregroundColor.g, foregroundColor.b, 0.15)
    readonly property color scrim: Qt.rgba(backgroundColor.r * 0.18, backgroundColor.g * 0.18, backgroundColor.b * 0.18, 0.62)

    // Borders, specular glass edge, and separators
    readonly property color outline: Qt.rgba(foregroundColor.r, foregroundColor.g, foregroundColor.b, 0.11)
    readonly property color outlineStrong: Qt.rgba(foregroundColor.r, foregroundColor.g, foregroundColor.b, 0.19)
    readonly property color divider: Qt.rgba(foregroundColor.r, foregroundColor.g, foregroundColor.b, 0.09)
    readonly property color glassHighlight: Qt.rgba(1, 1, 1, 0.085)

    // Text hierarchy
    readonly property color textMain: foregroundColor
    readonly property color textMuted: Qt.rgba(foregroundColor.r, foregroundColor.g, foregroundColor.b, 0.74)
    readonly property color textDim: Qt.rgba(foregroundColor.r, foregroundColor.g, foregroundColor.b, 0.48)

    function color(i) {
        return (adapter.colors && adapter.colors[i]) ? adapter.colors[i] : "#5972DB";
    }

    function alpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a);
    }

    FileView {
        readonly property string configHome: Quickshell.env("XDG_CONFIG_HOME")
            || `${Quickshell.env("HOME")}/.config`
        path: `${configHome}/quickshell/colors.json`
        watchChanges: true
        onFileChanged: reload()

        JsonAdapter {
            id: adapter
            property string wallpaper: ""
            property string background: "#1e1e2e"
            property string foreground: "#cdd6f4"
            property string cursor: "#f5e0dc"
            property var colors: []
        }
    }
}
