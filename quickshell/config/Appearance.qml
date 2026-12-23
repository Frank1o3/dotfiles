pragma Singleton
import QtQuick
import Quickshell
import qs.services

// Shared visual tokens, depth scale, and Game Mode-aware motion system.
// Keeps every shell surface, control, and transition coherent with Hyprland.
Singleton {
    // Corner geometry: compact desktop scale with soft corners
    readonly property int radiusSmall: 6
    readonly property int radiusMedium: 8
    readonly property int radius: 10
    readonly property int cardRadius: 12
    readonly property int radiusLarge: 16
    readonly property int radiusXLarge: 20

    // Spacing & layout rhythm
    readonly property int spacingTight: 4
    readonly property int spacing: 8
    readonly property int spacingMedium: 12
    readonly property int sectionSpacing: 14
    readonly property int cardPadding: 16
    readonly property int barHeight: 48
    readonly property int controlHeight: 34

    // Typography: modern sans-serif for UI, Nerd Font for glyphs/mono
    readonly property string fontFamily: "Inter"
    readonly property string monoFont: "JetBrainsMono Nerd Font"
    readonly property string iconFont: "JetBrainsMono Nerd Font"
    readonly property string emojiFont: "Noto Color Emoji"

    readonly property int fontSizeXSmall: 10
    readonly property int fontSizeSmall: 11
    readonly property int fontSize: 13
    readonly property int fontSizeLarge: 16
    readonly property int fontSizeTitle: 21

    readonly property int iconSizeSmall: 13
    readonly property int iconSize: 15
    readonly property int iconSizeLarge: 18

    // Surface translucency
    readonly property real barOpacity: 0.86
    readonly property real surfaceOpacity: 0.92
    readonly property real panelOpacity: 0.96

    // Unified motion timing — instant in Game Mode for zero-latency frames.
    readonly property int animInstant: GameMode.active ? 0 : 90
    readonly property int animFast: GameMode.active ? 0 : 150
    readonly property int animNormal: GameMode.active ? 0 : 240
    readonly property int animSlow: GameMode.active ? 0 : 340

    // Harmonized easing curves matching Hyprland's fluid glass feel
    readonly property int easingStandard: Easing.OutCubic
    readonly property int easingEmphasized: Easing.OutExpo
    readonly property int easingExit: Easing.InCubic
    readonly property int easingPop: Easing.OutBack

    // Elevation & shadows (tuned for MultiEffect blur range 0.0–1.0)
    readonly property color shadowColorAmbient: "#48000000"
    readonly property int shadowRadiusSmall: 12
    readonly property int shadowRadiusMedium: 20
    readonly property int shadowRadiusLarge: 28

    readonly property real shadowBlurSmall: 0.35
    readonly property real shadowBlurMedium: 0.55
    readonly property real shadowBlurLarge: 0.78

    readonly property int shadowOffsetSmall: 2
    readonly property int shadowOffsetMedium: 4
    readonly property int shadowOffsetLarge: 7
}
