import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Effects
import QtQuick.Layouts
import ".."

Item {
    id: btn

    property string label: ""
    property string iconType: "home"
    property url iconSource: ""
    property bool active: false
    property bool collapsed: true
    property int badgeCount: 0

    signal clicked()

    readonly property color iconColor: btn.active
        ? (Theme.isDark ? Theme.activeNavIconDark : Theme.onAccentText)
        : (mouseArea.containsMouse ? Theme.textPrimary : Theme.textSecondary)

    readonly property string tooltipLabel: btn.label.replace("\n", " ")

    Layout.fillWidth: true
    Layout.preferredHeight: 44
    implicitHeight: 44

    // Soft glowing halo behind active pill
    Rectangle {
        visible: btn.active
        anchors.fill: pillBg
        anchors.margins: Theme.isDark ? -3 : -4
        radius: pillBg.radius + (Theme.isDark ? 3 : 4)
        color: Theme.isDark ? Theme.activeNavHaloDark : Theme.activeNavHaloLight
        opacity: btn.active ? 1.0 : 0.0

        Behavior on opacity { NumberAnimation { duration: Theme.durationNormal; easing.type: Theme.easingOut } }
    }

    // Subtle soft shadow under inactive light-mode white rounded square buttons
    Rectangle {
        visible: !Theme.isDark && !btn.active
        anchors.fill: pillBg
        anchors.topMargin: 3
        anchors.bottomMargin: -3
        radius: pillBg.radius
        color: Theme.glassShadow
        opacity: mouseArea.containsMouse ? 0.65 : 0.42
    }

    // Main rounded pill background
    Rectangle {
        id: pillBg
        anchors.fill: parent
        radius: 14
        color: btn.active
            ? (Theme.isDark ? Theme.activeNavBgDark : Theme.sidebarActiveEnd)
            : (Theme.isDark
                ? (mouseArea.containsMouse ? Theme.glassFillElevated : "transparent")
                : (mouseArea.containsMouse ? Theme.sidebarBtnLightHover : Theme.sidebarBtnLightBg))
        border.width: (!Theme.isDark || btn.active || mouseArea.containsMouse) ? 1 : 0
        border.color: btn.active
            ? (Theme.isDark ? Theme.activeNavBorderDark : Theme.glassBorder)
            : Theme.glassBorder

        // Sky-blue gradient fill for ACTIVE button in light mode only
        Rectangle {
            visible: !Theme.isDark && btn.active
            anchors.fill: parent
            radius: parent.radius
            gradient: Gradient {
                orientation: Gradient.Vertical
                GradientStop { position: 0.0; color: Theme.sidebarActiveStart }
                GradientStop { position: 1.0; color: Theme.sidebarActiveEnd }
            }
        }

        Behavior on color { ColorAnimation { duration: Theme.durationFast; easing.type: Theme.easingOut } }
        Behavior on border.color { ColorAnimation { duration: Theme.durationFast; easing.type: Theme.easingOut } }

        // Smooth subtle hover lift/scale + press feedback
        scale: (mouseArea.pressed && !Theme.reduceMotion) ? 0.94
            : ((mouseArea.containsMouse && !Theme.reduceMotion) ? 1.04 : 1.0)
        Behavior on scale { NumberAnimation { duration: Theme.durationFast; easing.type: Theme.easingOut } }
    }

    // Active left micro-indicator when expanded
    Rectangle {
        visible: !btn.collapsed && btn.active
        width: 3
        height: 18
        radius: 1.5
        color: Theme.isDark ? Theme.accentCyanBright : Theme.onAccentText
        anchors.left: parent.left
        anchors.leftMargin: 6
        anchors.verticalCenter: parent.verticalCenter
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: btn.collapsed ? 0 : 14
        anchors.rightMargin: btn.collapsed ? 0 : 12
        spacing: btn.collapsed ? 0 : 12

        // Icon wrapper (always centered when collapsed)
        Item {
            Layout.preferredWidth: btn.collapsed ? parent.width : 20
            Layout.preferredHeight: 20
            Layout.alignment: Qt.AlignVCenter

            Image {
                id: svgIcon
                anchors.centerIn: parent
                width: 20
                height: 20
                source: btn.iconSource
                sourceSize: Qt.size(40, 40)
                fillMode: Image.PreserveAspectFit
                smooth: true
                mipmap: true
                visible: false
            }

            MultiEffect {
                anchors.fill: svgIcon
                source: svgIcon
                visible: btn.iconSource.toString().length > 0
                colorization: 1.0
                colorizationColor: btn.iconColor
                scale: (mouseArea.containsMouse && !Theme.reduceMotion) ? 1.1 : 1.0
                Behavior on scale { NumberAnimation { duration: Theme.durationFast; easing.type: Theme.easingOut } }
            }

            // Pulsing red alert dot on collapsed icon
            Rectangle {
                visible: btn.badgeCount > 0 && btn.collapsed
                width: 8
                height: 8
                radius: 4
                color: Theme.statusCritical
                border.width: 1
                border.color: Theme.isDark ? Theme.alertDotBorderDark : Theme.onAccentText
                anchors.top: svgIcon.top
                anchors.right: svgIcon.right
                anchors.topMargin: -2
                anchors.rightMargin: -3

                SequentialAnimation on scale {
                    running: btn.badgeCount > 0 && btn.collapsed && !Theme.reduceMotion
                    loops: Animation.Infinite
                    NumberAnimation { to: 1.25; duration: 600; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 1.0; duration: 600; easing.type: Easing.InOutSine }
                }
            }
        }

        Text {
            visible: !btn.collapsed
            Layout.fillWidth: true
            text: btn.tooltipLabel
            color: btn.active
                ? (Theme.isDark ? Theme.navActiveTextDark : Theme.onAccentText)
                : (mouseArea.containsMouse ? Theme.textPrimary : Theme.textSecondary)
            font.family: Theme.fontSans
            font.pixelSize: 13
            font.weight: btn.active ? Font.DemiBold : Font.Medium
            elide: Text.ElideRight
            opacity: btn.collapsed ? 0.0 : 1.0
            Behavior on opacity { NumberAnimation { duration: Theme.durationFast; easing.type: Theme.easingOut } }
        }

        // Numeric badge when expanded
        Rectangle {
            visible: btn.badgeCount > 0 && !btn.collapsed
            Layout.preferredHeight: 18
            Layout.preferredWidth: Math.max(18, bTxt.implicitWidth + 8)
            radius: 9
            color: Theme.alertBadgeRed

            Text {
                id: bTxt
                anchors.centerIn: parent
                text: btn.badgeCount > 99 ? "99+" : String(btn.badgeCount)
                color: Theme.onAccentText
                font.family: Theme.fontSans
                font.pixelSize: 10
                font.weight: Font.Bold
            }
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: btn.clicked()
    }

    ToolTip {
        visible: btn.collapsed && mouseArea.containsMouse && btn.tooltipLabel.length > 0
        delay: 180
        x: btn.width + 12
        y: (btn.height - height) / 2
        padding: 8

        contentItem: Text {
            text: btn.tooltipLabel
            color: Theme.textPrimary
            font.family: Theme.fontSans
            font.pixelSize: 12
            font.weight: Font.Medium
        }

        background: Rectangle {
            color: Theme.tooltipBg
            border.color: Theme.glassBorder
            border.width: 1
            radius: 8
        }
    }
}
