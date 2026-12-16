pragma Singleton
import QtQuick

QtObject {
    id: theme

    property bool isDark: true

    // Font families (Windows Qt 6 native clean fonts)
    readonly property string fontSans: "Segoe UI"
    readonly property string fontMono: "Cascadia Mono"

    // Background & Surfaces
    readonly property color windowBg:         isDark ? "#070B21" : "#DCEFFE"
    readonly property color windowBgTop:      isDark ? "#110E2A" : "#E4F3FF"
    readonly property color sidebarBg:        isDark ? "#0C1129" : "#D0E7FB"
    readonly property color sidebarBorder:    isDark ? "#1B2244" : "#B5D5F2"
    readonly property color headerBorder:     isDark ? "#192040" : "#BCD8F3"

    readonly property color cardBg:           isDark ? "#0F132E" : "#E6F3FF"
    readonly property color cardBgElevated:   isDark ? "#141A3A" : "#EEF7FF"
    readonly property color cardBgInner:      isDark ? "#121735" : "#D9ECFD"
    readonly property color cardBorder:       isDark ? "#20284B" : "#BDDAF4"
    readonly property color cardBorderHover:  isDark ? "#323E6E" : "#94C2EC"

    // Text Colors
    readonly property color textPrimary:      isDark ? "#EEF2FF" : "#0F172A"
    readonly property color textSecondary:    isDark ? "#9CA6C4" : "#475569"
    readonly property color textMuted:        isDark ? "#6B7494" : "#64748B"

    // Sidebar Navigation Pills
    readonly property color navActiveBg:      isDark ? "#201B4D" : "#C0CEF9"
    readonly property color navActiveBorder:  isDark ? "#3B3182" : "#9FB3F2"
    readonly property color navHoverBg:       isDark ? "#141A38" : "#C2DDF7"
    readonly property color navIndicator:     isDark ? "#22D3EE" : "#0891B2"
    readonly property color navActiveText:    isDark ? "#F8FAFC" : "#3730A3"

    // Brand & Accents
    readonly property color accentPurple:     isDark ? "#784BF7" : "#6D4AE8"
    readonly property color accentPurpleHover:isDark ? "#8B64FA" : "#5B38D8"
    readonly property color accentPurpleSoft: isDark ? "#231B52" : "#DDD6FE"
    readonly property color accentCyan:       isDark ? "#38BDF8" : "#0284C7"
    readonly property color accentCyanBright: isDark ? "#22D3EE" : "#0891B2"
    readonly property color accentAmber:      isDark ? "#EAB308" : "#D97706"
    readonly property color accentAmberSoft:  isDark ? "#3A2D12" : "#FEF3C7"
    readonly property color accentPink:       isDark ? "#F472B6" : "#DB2777"

    // Status Colors
    readonly property color statusGreen:      isDark ? "#22C55E" : "#15803D"
    readonly property color statusGreenBg:    isDark ? "#0D2B26" : "#C4E4DB"
    readonly property color statusGreenBorder:isDark ? "#1E5C4B" : "#8AD0BF"

    // Controls / Inputs / Pills
    readonly property color pillBg:           isDark ? "#111736" : "#CFE5FA"
    readonly property color pillBorder:       isDark ? "#242D54" : "#AECFEB"
    readonly property color inputBg:          isDark ? "#0B0F26" : "#FFFFFF"
    readonly property color inputBorder:      isDark ? "#232B52" : "#B8D5F0"

    // Tooltip & Overlay
    readonly property color tooltipBg:        isDark ? "#161D42" : "#FFFFFF"
    readonly property color tooltipBorder:    isDark ? "#354175" : "#A6CBEB"
    readonly property color overlayScrim:     isDark ? "#C4050817" : "#990F172A"
    readonly property color tourCardBg:       isDark ? "#101633" : "#F5FAFF"
    readonly property color tourCardBorder:   isDark ? "#3A457A" : "#8BBCEB"
}
