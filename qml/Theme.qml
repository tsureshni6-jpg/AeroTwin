pragma Singleton
import QtQuick

QtObject {
    id: theme

    property bool isDark: true
    property bool reduceMotion: false
    property real windowWidth: 1440

    // Responsive density mode from window width: compact (<900), regular (900-1400), wide (>1400)
    readonly property string density: windowWidth < 900 ? "compact" : (windowWidth <= 1400 ? "regular" : "wide")
    readonly property bool isCompact: density === "compact"
    readonly property bool isWide: density === "wide"
    readonly property real densityScale: isCompact ? 0.90 : (isWide ? 1.0 : 0.95)
    readonly property int pageMargin: isCompact ? 12 : (isWide ? 20 : 16)
    readonly property int cardPad: isCompact ? 12 : (isWide ? 16 : 14)
    readonly property int sectionGap: isCompact ? 10 : (isWide ? 14 : 12)
    readonly property int metricCardHeight: isCompact ? 94 : (isWide ? 108 : 100)
    readonly property int tempCardHeight: isCompact ? 92 : (isWide ? 106 : 98)

    // Motion tokens (120 / 220 / 400 ms OutCubic, instant when Reduce motion is on)
    readonly property int animDuration:       reduceMotion ? 0 : 220
    readonly property int animSlow:           reduceMotion ? 0 : 400
    readonly property int durationFast:       reduceMotion ? 0 : 120
    readonly property int durationNormal:     reduceMotion ? 0 : 220
    readonly property int durationSlow:       reduceMotion ? 0 : 400
    readonly property int easingOut:          Easing.OutCubic

    // Typography hierarchy (px, weights, letter spacing)
    readonly property int typeDisplay:        34
    readonly property int typeTitle:          24
    readonly property int typeSubtitle:       15
    readonly property int typeBody:           13
    readonly property int typeLabel:          10
    readonly property int typeValue:          26
    readonly property int typeCaption:        11

    readonly property int weightDisplay:      Font.Bold
    readonly property int weightTitle:        Font.Bold
    readonly property int weightSubtitle:     Font.Medium
    readonly property int weightBody:         Font.Normal
    readonly property int weightLabel:        Font.DemiBold
    readonly property int weightValue:        Font.Bold

    readonly property real spacingDisplay:    -0.4
    readonly property real spacingTitle:      -0.2
    readonly property real spacingSubtitle:    0.0
    readonly property real spacingBody:        0.0
    readonly property real spacingLabel:       1.4
    readonly property real spacingValue:      -0.5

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

    // Typography (loaded via FontLoader from assets/fonts/; clean Segoe UI fallbacks)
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
    readonly property string fontDisplay:     _pickFont(loadedFontDisplay, ["Playfair Display", "Instrument Serif", "Segoe UI"])
    readonly property string fontSans:        _pickFont(loadedFontSans, ["Inter", "Segoe UI"])
    readonly property string fontMono:        _pickFont(loadedFontMono, ["JetBrains Mono", "Cascadia Mono", "Consolas", "Segoe UI"])

    // Responsive scaled radius for light mode (approx 22-24 px at 1672 px window width)
    readonly property real radiusCardLight:   Math.max(16, Math.min(26, Math.round(23 * (windowWidth / 1672.0))))
    readonly property real radiusCardScaled:  isDark ? 20 : radiusCardLight

    // Layout tokens (8 px grid, consistent corner radius)
    readonly property int gridUnit:           8
    readonly property int radiusCard:         18
    readonly property int radiusControl:      10

    // Background & Surfaces (Deep navy purple/blue dark / dreamy sky-lavender-lilac light — no pure white/black)
    readonly property color windowBg:         isDark ? "#06091B" : "#B8B6F3"
    readonly property color windowBgTop:      isDark ? "#121036" : "#A3CDF8"
    readonly property color sidebarBg:        isDark ? "#090D24" : "#E8EEF8"
    readonly property color sidebarBorder:    isDark ? "#1FFFFFFF" : "#B3FFFFFF"
    readonly property color headerBorder:     isDark ? "#1AFFFFFF" : "#A6FFFFFF"

    readonly property color cardBg:           isDark ? "#0E132E" : "#80FFFFFF"
    readonly property color cardBgElevated:   isDark ? "#141B3E" : "#9EFFFFFF"
    readonly property color cardBgInner:      isDark ? "#0B1028" : "#66FFFFFF"
    readonly property color cardBorder:       isDark ? "#1FFFFFFF" : "#B3FFFFFF"
    readonly property color cardBorderHover:  isDark ? "#4D22D3EE" : "#D9FFFFFF"

    // Premium Card Surface (lighter top-left highlight + 1 px inner border)
    readonly property color cardGradientTop:    isDark ? "#1B214A" : "#94FFFFFF"
    readonly property color cardGradientBottom: isDark ? "#0B1029" : "#70FFFFFF"
    readonly property color cardSurfaceTop:     cardGradientTop
    readonly property color cardSurfaceBottom:  cardGradientBottom
    readonly property color cardTopHighlight:   isDark ? "#33FFFFFF" : "#E0FFFFFF"
    readonly property color cardHighlight:      cardTopHighlight
    readonly property color cardInnerBorder:    isDark ? "#24FFFFFF" : "#99FFFFFF"

    // Elevation / Shadow Colours (soft blue-violet shadow in light mode)
    readonly property color shadowSoft:       isDark ? "#40020512" : "#24465AB4"
    readonly property color shadowMedium:     isDark ? "#66020512" : "#2E465AB4"
    readonly property color shadowStrong:     isDark ? "#99020512" : "#38465AB4"
    readonly property color elevationTint:    isDark ? "#0DFFFFFF" : "#66FFFFFF"

    // Glow Colours (cyan, purple, amber, red)
    readonly property color glowCyan:         isDark ? "#3322D3EE" : "#3029B4F6"
    readonly property color glowPurple:       isDark ? "#337C3AED" : "#2E8B4FE0"
    readonly property color glowAmber:        isDark ? "#33F59E0B" : "#28D97706"
    readonly property color glowRed:          isDark ? "#33EF4444" : "#28DC2626"
    readonly property color glowCyanSoft:     isDark ? "#1E22D3EE" : "#2029B4F6"
    readonly property color glowPurpleSoft:   isDark ? "#247C3AED" : "#208B4FE0"

    // Text Colors (dark navy in light mode, >= 4.5:1 contrast on light glass)
    readonly property color textPrimary:      isDark ? "#EEF2FF" : "#14233F"
    readonly property color textSecondary:    isDark ? "#9CA6C4" : "#4A5878"
    readonly property color textMuted:        isDark ? "#7A86A8" : "#566587"

    // Sidebar Navigation Pills
    readonly property color navActiveBg:      isDark ? "#18224A" : "#29B4F6"
    readonly property color navActiveBorder:  isDark ? "#4022D3EE" : "#80FFFFFF"
    readonly property color navHoverBg:       isDark ? "#111A38" : "#99FFFFFF"
    readonly property color navIndicator:     isDark ? "#22D3EE" : "#1C8CE6"
    readonly property color navActiveText:    isDark ? "#F8FAFC" : "#FFFFFF"

    // Brand & Accents (reference vibrant sky-blue, blue-violet, cyan, pink-magenta in light mode)
    readonly property color accentPurple:     isDark ? "#7C3AED" : "#7B52E8"
    readonly property color accentPurpleHover:isDark ? "#8B5CF6" : "#6D41E0"
    readonly property color accentPurpleSoft: isDark ? "#21194A" : "#E6DDFC"
    readonly property color accentCyan:       isDark ? "#38BDF8" : "#1C8CE6"
    readonly property color accentCyanBright: isDark ? "#22D3EE" : "#15B8D0"
    readonly property color accentAmber:      isDark ? "#F59E0B" : "#B45309"
    readonly property color accentAmberSoft:  isDark ? "#33240C" : "#FDECC8"
    readonly property color accentPink:       isDark ? "#F472B6" : "#D43FC9"

    // Status Colors (mint green badge #B8F0DF with dark green text >= 4.5:1)
    readonly property color statusGreen:      isDark ? "#22C55E" : "#0B6950"
    readonly property color statusGreenBg:    isDark ? "#0D2B26" : "#B8F0DF"
    readonly property color statusGreenBorder:isDark ? "#1E5C4B" : "#86DFC4"

    // Controls / Inputs / Pills (translucent frosted white pills in light mode)
    readonly property color pillBg:           isDark ? "#0E1633" : "#8CFFFFFF"
    readonly property color pillBorder:       isDark ? "#24FFFFFF" : "#C4FFFFFF"
    readonly property color inputBg:          isDark ? "#080D22" : "#80FFFFFF"
    readonly property color inputBorder:      isDark ? "#22FFFFFF" : "#C4FFFFFF"

    // Tooltip & Overlay
    readonly property color tooltipBg:        isDark ? "#131C3D" : "#D9F6F8FF"
    readonly property color tooltipBorder:    isDark ? "#3A22D3EE" : "#B3FFFFFF"
    readonly property color overlayScrim:     isDark ? "#C4050817" : "#6614233F"
    readonly property color tourCardBg:       isDark ? "#0E1531" : "#EBF4F7FF"
    readonly property color tourCardBorder:   isDark ? "#4022D3EE" : "#998B4FE0"

    // Glassmorphism Tokens (dark untouched; light frosted white ~48-55% fill, 70% white border, soft blue-violet shadow)
    property bool glassBlurEnabled:           true
    property var glassSource:                 null
    readonly property color glassFill:        isDark ? Qt.rgba(1, 1, 1, 0.09) : Qt.rgba(1, 1, 1, 0.49)
    readonly property color glassFillElevated:isDark ? Qt.rgba(1, 1, 1, 0.13) : Qt.rgba(1, 1, 1, 0.64)
    readonly property color glassFillInner:   isDark ? Qt.rgba(1, 1, 1, 0.06) : Qt.rgba(1, 1, 1, 0.56)
    readonly property color glassSidebarFill: isDark ? Qt.rgba(0.05, 0.06, 0.16, 0.36) : Qt.rgba(1, 1, 1, 0.46)
    readonly property color glassBorder:      isDark ? Qt.rgba(1, 1, 1, 0.18) : Qt.rgba(1, 1, 1, 0.72)
    readonly property color glassBorderHover: isDark ? Qt.rgba(0.13, 0.83, 0.93, 0.48) : Qt.rgba(0.16, 0.71, 0.96, 0.65)
    readonly property color glassInnerBorder: isDark ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(1, 1, 1, 0.55)
    readonly property color glassHighlight:   isDark ? Qt.rgba(1, 1, 1, 0.28) : Qt.rgba(1, 1, 1, 0.90)
    readonly property color glassShadow:      isDark ? Qt.rgba(0.01, 0.01, 0.05, 0.42) : Qt.rgba(70 / 255.0, 90 / 255.0, 180 / 255.0, 0.18)
    readonly property color glassOverlay:     isDark ? Qt.rgba(0.02, 0.02, 0.08, 0.28) : Qt.rgba(1, 1, 1, 0.0)
    readonly property int glassBlurRadius:    32
    readonly property real glassBlurStrength: 0.78

    // Expressive semantic palette for purple/magenta/blue glass (>= 4.5:1 text contrast in both themes)
    readonly property color accentPrimary:        isDark ? "#22D3EE" : "#1C8CE6"   // Electric cyan / vibrant sky blue
    readonly property color accentSecondary:      isDark ? "#C084FC" : "#8B4FE0"   // Luminous violet / blue-violet
    readonly property color accentSecondaryGlow:  isDark ? "#40C084FC" : "#338B4FE0"

    // Status: Normal (mint #B8F0DF bg / dark green #0B6950 text >= 4.5:1 in light mode)
    readonly property color statusNormal:         isDark ? "#2DD4BF" : "#0B6950"
    readonly property color statusNormalBg:       isDark ? "#262DD4BF" : "#B8F0DF"
    readonly property color statusNormalBorder:   isDark ? "#662DD4BF" : "#8CE3C8"
    readonly property color statusNormalGlow:     isDark ? "#332DD4BF" : "#260E7A5E"

    // Status: Warning (soft amber bg / dark amber text in light mode)
    readonly property color statusWarning:        isDark ? "#FBBF24" : "#92400E"
    readonly property color statusWarningBg:      isDark ? "#26FBBF24" : "#FDE6B8"
    readonly property color statusWarningBorder:  isDark ? "#66FBBF24" : "#F5CA7A"
    readonly property color statusWarningGlow:    isDark ? "#33FBBF24" : "#2492400E"

    // Status: Critical (soft rose bg / dark red text in light mode)
    readonly property color statusCritical:       isDark ? "#FB7185" : "#9F1239"
    readonly property color statusCriticalBg:     isDark ? "#29FB7185" : "#FAD4DC"
    readonly property color statusCriticalBorder: isDark ? "#73FB7185" : "#F2A8B8"
    readonly property color statusCriticalGlow:   isDark ? "#59FB7185" : "#289F1239"

    // Light-mode-only reference accent tokens (gradients & blade temp bars)
    readonly property color heroGradStart:        "#3B6FF0"
    readonly property color heroGradEnd:          "#8B4FE0"
    readonly property color sidebarActiveStart:   "#29B4F6"
    readonly property color sidebarActiveEnd:     "#1C8CE6"
    readonly property color sidebarBtnLightBg:    Qt.rgba(1, 1, 1, 0.72)
    readonly property color sidebarBtnLightHover: Qt.rgba(1, 1, 1, 0.88)
    readonly property color bladeTempBlue:        "#1E78E6"
    readonly property color bladeBarStart:        "#19B5F0"
    readonly property color bladeBarEnd:          "#1E90FF"
    readonly property color bladeBarTrack:        Qt.rgba(1, 1, 1, 0.60)
    readonly property color profileGradStart:     "#7C5CFF"
    readonly property color profileGradEnd:       "#A855F7"
    readonly property color bellBadgePink:        "#F0487F"
    readonly property color titleUnderlineStart:  "#8B4FE0"
    readonly property color metricBlueStart:      "#1F5FD0"
    readonly property color metricBlueEnd:        "#1F5FD0"
    readonly property color metricPurpleStart:    "#9B4FE0"
    readonly property color metricPurpleEnd:      "#C04FD0"
    readonly property color metricCyanStart:      "#15B8D0"
    readonly property color metricCyanEnd:        "#15B8D0"
    readonly property color metricPinkStart:      "#F0487F"
    readonly property color metricPinkEnd:        "#D43FC9"
    readonly property color chartGridLight:       Qt.rgba(74 / 255.0, 88 / 255.0, 120 / 255.0, 0.22)
    readonly property color chartSubGridLight:    Qt.rgba(74 / 255.0, 88 / 255.0, 120 / 255.0, 0.10)
    readonly property color chartTooltipLight:    Qt.rgba(1, 1, 1, 0.88)
    readonly property color onAccentText:         "#FFFFFF"
    readonly property color darkOnAccentText:     "#061024"
    readonly property color lightSelectionRing:   "#0F172A"
    readonly property color highlightChipBgLight: "#BFDBFE"
    readonly property color highlightChipBgDark:  "#233558"
    readonly property color flowCanvasBgLight:    "#EBF2FA"
    readonly property color flowCanvasBgDark:     "#090D20"
    readonly property color flowObstacleBgDark:   "#080D21"
    readonly property color flowCrosshairLight:   "#1C8CE6"
    readonly property color flowCrosshairDark:    "#7DD3FC"
    readonly property color flowRingDark:         "#FDE047"
    readonly property color probeBgLight:         "#EBF5F8FF"
    readonly property color probeBorderLight:     "#C4FFFFFF"
    readonly property color probeBgDark:          "#E60C1129"
    readonly property color probeBorderDark:      "#35447A"
    readonly property color tableSelLight:        "#C7D2FE"
    readonly property color tableSelDark:         "#1C184A"
    readonly property color trainSelLight:        "#D4E6FA"
    readonly property color trainSelDark:         "#1C183C"
    readonly property color exportPaperLight:     "#F7F9FF"
    readonly property color exportPaperDark:      "#0C1128"
    readonly property color activeNavBorderDark:  "#7522D3EE"
    readonly property color activeNavBgDark:      "#3022D3EE"
    readonly property color activeNavHaloDark:    "#3822D3EE"
    readonly property color activeNavHaloLight:   "#4D29B4F6"
    readonly property color activeNavIconDark:    "#E0F2FE"
    readonly property color navActiveTextDark:    "#F8FAFC"
    readonly property color alertDotBorderDark:   "#0B0E24"
    readonly property color alertBadgeRed:        "#EF4444"
}
