import QtQuick
import QtQuick.Effects
import ".."

Item {
    id: panel

    // Public API
    property real radius: 20
    property color fillColor: Theme.glassFill
    property color borderColor: Theme.glassBorder
    property color innerBorderColor: Theme.glassInnerBorder
    property color highlightColor: Theme.glassHighlight
    property color shadowColor: Theme.glassShadow
    property int borderWidth: 1
    property bool showShadow: true
    property bool showInnerHighlight: true
    property bool blurEnabled: Theme.glassBlurEnabled
    property int blurRadius: Theme.glassBlurRadius
    property real blurStrength: Theme.glassBlurStrength
    property var glassSource: Theme.glassSource
    property bool hovered: false
    property real shadowOffsetY: hovered ? 8 : 4
    property real shadowOpacity: hovered ? 0.85 : 0.55
    property bool clipContent: false

    // Internal computed sourceRect mapped to glassSource coordinates
    property rect _bgRect: Qt.rect(0, 0, 1, 1)
    readonly property bool _canBlur: panel.blurEnabled
        && panel.glassSource !== null
        && panel.width > 1
        && panel.height > 1
        && panel.visible

    function refreshBlur() {
        if (!panel._canBlur || !panel.glassSource)
            return
        var pt = panel.mapToItem(panel.glassSource, 0, 0)
        var rx = Math.max(0, Math.min(panel.glassSource.width - 1, pt.x))
        var ry = Math.max(0, Math.min(panel.glassSource.height - 1, pt.y))
        var rw = Math.max(1, Math.min(panel.glassSource.width - rx, panel.width))
        var rh = Math.max(1, Math.min(panel.glassSource.height - ry, panel.height))
        panel._bgRect = Qt.rect(rx, ry, rw, rh)
        blurSource.scheduleUpdate()
    }

    onXChanged: blurDebounce.restart()
    onYChanged: blurDebounce.restart()
    onWidthChanged: blurDebounce.restart()
    onHeightChanged: blurDebounce.restart()
    onVisibleChanged: if (visible) blurDebounce.restart()
    onGlassSourceChanged: blurDebounce.restart()
    Component.onCompleted: blurDebounce.restart()

    Connections {
        target: Theme
        function onIsDarkChanged() { blurDebounce.restart() }
        function onGlassBlurEnabledChanged() { if (Theme.glassBlurEnabled) blurDebounce.restart() }
    }

    Connections {
        target: panel.glassSource
        function onWidthChanged() { blurDebounce.restart() }
        function onHeightChanged() { blurDebounce.restart() }
    }

    Timer {
        id: blurDebounce
        interval: 16
        repeat: false
        onTriggered: panel.refreshBlur()
    }

    // Soft outer drop shadow (exact existing behavior in dark mode)
    Rectangle {
        visible: panel.showShadow && Theme.isDark
        z: -2
        anchors.fill: parent
        anchors.topMargin: panel.shadowOffsetY
        anchors.bottomMargin: -panel.shadowOffsetY
        anchors.leftMargin: panel.hovered ? -2 : 0
        anchors.rightMargin: panel.hovered ? -2 : 0
        radius: panel.radius + (panel.hovered ? 2 : 0)
        color: panel.shadowColor
        opacity: panel.shadowOpacity

        Behavior on anchors.topMargin { NumberAnimation { duration: Theme.durationNormal; easing.type: Theme.easingOut } }
        Behavior on anchors.bottomMargin { NumberAnimation { duration: Theme.durationNormal; easing.type: Theme.easingOut } }
        Behavior on opacity { NumberAnimation { duration: Theme.durationNormal; easing.type: Theme.easingOut } }
    }

    // Light-mode-only soft blue-violet blurred shadow (blur 30, offset y 8)
    Item {
        visible: panel.showShadow && !Theme.isDark && panel.width > 1 && panel.height > 1
        z: -2
        anchors.fill: parent
        anchors.margins: -36

        Rectangle {
            id: lightShadowShape
            anchors.fill: parent
            anchors.margins: 36
            anchors.topMargin: 36 + (panel.hovered ? 10 : 8)
            anchors.bottomMargin: 36 - (panel.hovered ? 10 : 8)
            radius: panel.radius
            color: panel.shadowColor
            visible: false
        }

        MultiEffect {
            anchors.fill: parent
            source: lightShadowShape
            blurEnabled: true
            blur: 0.95
            blurMax: 30
            autoPaddingEnabled: false
            opacity: panel.hovered ? 1.0 : 0.85
            Behavior on opacity { NumberAnimation { duration: Theme.durationNormal; easing.type: Theme.easingOut } }
        }
    }

    // Offscreen rounded mask for crisp frosted clipping
    Item {
        id: maskContainer
        anchors.fill: parent
        visible: false
        layer.enabled: panel._canBlur

        Rectangle {
            anchors.fill: parent
            radius: panel.radius
            color: Theme.onAccentText
        }
    }

    // Capture the exact region of the background behind this panel (static update for smooth laptop FPS)
    ShaderEffectSource {
        id: blurSource
        visible: false
        sourceItem: panel._canBlur ? panel.glassSource : null
        sourceRect: panel._bgRect
        live: false
        smooth: true
    }

    // Real frosted blur behind the translucent fill (falls back cleanly when _canBlur is false)
    MultiEffect {
        id: frostedBlur
        visible: panel._canBlur
        anchors.fill: parent
        source: blurSource
        autoPaddingEnabled: false
        blurEnabled: true
        blur: panel.blurStrength
        blurMax: panel.blurRadius
        maskEnabled: true
        maskSource: maskContainer
        maskSpreadAtMin: 0.0
        maskThresholdMin: 0.5
        z: -1
    }

    // Translucent glass surface fill + 1 px soft light border
    Rectangle {
        id: glassSurface
        anchors.fill: parent
        radius: panel.radius
        color: panel.fillColor
        border.width: panel.borderWidth
        border.color: panel.borderColor
        clip: panel.clipContent

        Behavior on color { ColorAnimation { duration: Theme.durationFast; easing.type: Theme.easingOut } }
        Behavior on border.color { ColorAnimation { duration: Theme.durationNormal; easing.type: Theme.easingOut } }

        // Subtle inner rim for glass depth
        Rectangle {
            visible: panel.showInnerHighlight
            anchors.fill: parent
            anchors.margins: 1
            radius: Math.max(0, panel.radius - 1)
            color: "transparent"
            border.width: 1
            border.color: panel.innerBorderColor
        }

        // Top-left specular glass sheen hairline
        Rectangle {
            visible: panel.showInnerHighlight
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: panel.radius
            anchors.rightMargin: panel.radius
            height: 1
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: panel.highlightColor }
                GradientStop { position: 0.65; color: "transparent" }
            }
        }
    }
}
