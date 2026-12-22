pragma Singleton
import QtQuick

QtObject {
    id: theme

    property bool isDark: true
    property bool reduceMotion: false

    // Motion tokens (120 / 220 / 400 ms OutCubic, instant when Reduce motion is on)
    readonly property int animDuration:       reduceMotion ? 0 : 220
    readonly property int animSlow:           reduceMotion ? 0 : 400
    readonly property int durationFast:       reduceMotion ? 0 : 120
    readonly property int durationNormal:     reduceMotion ? 0 : 220
    readonly property int durationSlow:       reduceMotion ? 0 : 400
    readonly property int easingOut:          Easing.OutCubic

    // Type scale (px)
    readonly property int typeDisplay:        32
    readonly property int typeTitle:          21
    readonly property int typeBody:           13
    readonly property int typeCaption:        11

    // Spacing scale (px)
    readonly property int spaceXs:            4
    readonly property int spaceSm:            8
    readonly property int spaceMd:            12
    readonly property int spaceLg:            16
    readonly property int spaceXl:            24
    readonly property int space2xl:           32

    // Radius scale (px)
    readonly property int radiusSm:           8
    readonly property int radiusMd:           12
    readonly property int radiusLg:           18

    // Runtime FontLoader overrides (populated by Main.qml when assets/fonts files exist)
    property string loadedFontDisplay:        ""
    property string loadedFontSans:           ""
    property string loadedFontMono:           ""

    // Typography (prefers Sora / Inter / JetBrains Mono when loaded/installed, clean Windows fallbacks)
    function _pickFont(loaded, candidates) {
        if (loaded && loaded.length > 0)
            return loaded
        var avail = Qt.fontFamilies()
        for (var i = 0; i < candidates.length; i++) {
            if (avail.indexOf(candidates[i]) !== -1)
                return candidates[i]
        }
        return candidates[candidates.length - 1]
    }
    readonly property string fontDisplay:     _pickFont(loadedFontDisplay, ["Sora", "Segoe UI"])
    readonly property string fontSans:        _pickFont(loadedFontSans, ["Inter", "Segoe UI"])
    readonly property string fontMono:        _pickFont(loadedFontMono, ["JetBrains Mono", "Cascadia Mono", "Consolas", "Segoe UI"])

    // Layout tokens (8 px grid, consistent corner radius)
    readonly property int gridUnit:           8
    readonly property int radiusCard:         18
    readonly property int radiusControl:      10

    // Background & Surfaces (Deep navy with subtle purple tint / clean sky-blue light)
    readonly property color windowBg:         isDark ? "#06091B" : "#E4F2FE"
    readonly property color windowBgTop:      isDark ? "#121036" : "#F2F8FF"
    readonly property color sidebarBg:        isDark ? "#090D24" : "#D6E9FB"
    readonly property color sidebarBorder:    isDark ? "#1FFFFFFF" : "#220F172A"
    readonly property color headerBorder:     isDark ? "#1AFFFFFF" : "#1F0F172A"

    readonly property color cardBg:           isDark ? "#0E132E" : "#EAF4FF"
    readonly property color cardBgElevated:   isDark ? "#141B3E" : "#F6FAFF"
    readonly property color cardBgInner:      isDark ? "#0B1028" : "#DFEEFD"
    readonly property color cardBorder:       isDark ? "#1FFFFFFF" : "#260F172A"
    readonly property color cardBorderHover:  isDark ? "#4D22D3EE" : "#550284C7"

    // Premium Card Surface (lighter top-left highlight + 1 px inner border)
    readonly property color cardGradientTop:    isDark ? "#1B214A" : "#FFFFFF"
    readonly property color cardGradientBottom: isDark ? "#0B1029" : "#E4F1FD"
    readonly property color cardSurfaceTop:     cardGradientTop
    readonly property color cardSurfaceBottom:  cardGradientBottom
    readonly property color cardTopHighlight:   isDark ? "#33FFFFFF" : "#E6FFFFFF"
    readonly property color cardHighlight:      cardTopHighlight
    readonly property color cardInnerBorder:    isDark ? "#24FFFFFF" : "#99FFFFFF"

    // Elevation / Shadow Colours
    readonly property color shadowSoft:       isDark ? "#40020512" : "#1A0F172A"
    readonly property color shadowMedium:     isDark ? "#66020512" : "#260F172A"
    readonly property color shadowStrong:     isDark ? "#99020512" : "#330F172A"
    readonly property color elevationTint:    isDark ? "#0DFFFFFF" : "#66FFFFFF"

    // Glow Colours (cyan, purple, amber, red)
    readonly property color glowCyan:         isDark ? "#3322D3EE" : "#220284C7"
    readonly property color glowPurple:       isDark ? "#337C3AED" : "#1F6D4AE8"
    readonly property color glowAmber:        isDark ? "#33F59E0B" : "#22B45309"
    readonly property color glowRed:          isDark ? "#33EF4444" : "#22B91C1C"
    readonly property color glowCyanSoft:     isDark ? "#1E22D3EE" : "#160284C7"
    readonly property color glowPurpleSoft:   isDark ? "#247C3AED" : "#146D4AE8"

    // Text Colors (light mode keeps >= 6:1 contrast on cards/window)
    readonly property color textPrimary:      isDark ? "#EEF2FF" : "#0B1220"
    readonly property color textSecondary:    isDark ? "#9CA6C4" : "#1F2937"
    readonly property color textMuted:        isDark ? "#7A86A8" : "#475569"

    // Sidebar Navigation Pills
    readonly property color navActiveBg:      isDark ? "#18224A" : "#C9DCF9"
    readonly property color navActiveBorder:  isDark ? "#4022D3EE" : "#500284C7"
    readonly property color navHoverBg:       isDark ? "#111A38" : "#CFE4FA"
    readonly property color navIndicator:     isDark ? "#22D3EE" : "#0284C7"
    readonly property color navActiveText:    isDark ? "#F8FAFC" : "#0B1220"

    // Brand & Accents (electric cyan primary; purple soft secondary; amber/red for warnings)
    readonly property color accentPurple:     isDark ? "#7C3AED" : "#6D4AE8"
    readonly property color accentPurpleHover:isDark ? "#8B5CF6" : "#5B38D8"
    readonly property color accentPurpleSoft: isDark ? "#21194A" : "#DDD6FE"
    readonly property color accentCyan:       isDark ? "#38BDF8" : "#0284C7"
    readonly property color accentCyanBright: isDark ? "#22D3EE" : "#0891B2"
    readonly property color accentAmber:      isDark ? "#F59E0B" : "#B45309"
    readonly property color accentAmberSoft:  isDark ? "#33240C" : "#FEF3C7"
    readonly property color accentPink:       isDark ? "#F472B6" : "#BE185D"

    // Status Colors
    readonly property color statusGreen:      isDark ? "#22C55E" : "#15803D"
    readonly property color statusGreenBg:    isDark ? "#0D2B26" : "#C4E4DB"
    readonly property color statusGreenBorder:isDark ? "#1E5C4B" : "#8AD0BF"

    // Controls / Inputs / Pills
    readonly property color pillBg:           isDark ? "#0E1633" : "#D6E8FA"
    readonly property color pillBorder:       isDark ? "#24FFFFFF" : "#260F172A"
    readonly property color inputBg:          isDark ? "#080D22" : "#FFFFFF"
    readonly property color inputBorder:      isDark ? "#22FFFFFF" : "#2B0F172A"

    // Tooltip & Overlay
    readonly property color tooltipBg:        isDark ? "#131C3D" : "#FFFFFF"
    readonly property color tooltipBorder:    isDark ? "#3A22D3EE" : "#3B0284C7"
    readonly property color overlayScrim:     isDark ? "#C4050817" : "#990F172A"
    readonly property color tourCardBg:       isDark ? "#0E1531" : "#F5FAFF"
    readonly property color tourCardBorder:   isDark ? "#4022D3EE" : "#8BBCEB"
}
