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

    // Light-mode-only soft blue-violet blurred shadow (solid shape, never reads stale background)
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

    // Translucent glass surface fill + 1 px soft light border (no stale per-panel background blur)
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
