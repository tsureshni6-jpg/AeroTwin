import QtQuick
import ".."

Item {
    id: card
    property string bladeName: "Blade 01"
    property real temperature: 0
    property real warnLimit: 75
    property real dangerLimit: 90
    property real maxScale: Math.max(1, dangerLimit * 1.2)

    readonly property bool isDanger: shown >= dangerLimit
    readonly property bool isWarn: shown >= warnLimit && !isDanger
    readonly property color statusColor: isDanger
        ? Theme.statusCritical
        : (isWarn ? Theme.statusWarning : Theme.statusNormal)
    readonly property color statusBg: isDanger
        ? Theme.statusCriticalBg
        : (isWarn ? Theme.statusWarningBg : Theme.statusNormalBg)
    readonly property color statusGlow: isDanger
        ? Theme.statusCriticalGlow
        : (isWarn ? Theme.statusWarningGlow : Theme.statusNormalGlow)
    readonly property string statusText: isDanger ? "DANGER" : (isWarn ? "HIGH" : (Theme.isDark ? "NORMAL" : "Normal"))

    property real shown: temperature                       // smooth number on screen
    Behavior on shown { NumberAnimation { duration: Theme.durationSlow; easing.type: Theme.easingOut } }

    implicitHeight: Theme.tempCardHeight

    HoverHandler {
        id: tempHover
    }
    TapHandler {
        id: tempTap
    }

    // Hover lift (-3 px) + subtle press scale feedback
    scale: (tempTap.pressed && !Theme.reduceMotion) ? 0.985 : 1.0
    Behavior on scale { NumberAnimation { duration: Theme.durationFast; easing.type: Theme.easingOut } }
    transform: Translate {
        y: (tempHover.hovered && !Theme.reduceMotion) ? -3 : 0
        Behavior on y { NumberAnimation { duration: Theme.durationNormal; easing.type: Theme.easingOut } }
    }

    GlassPanel {
        anchors.fill: parent
        radius: Theme.radiusCardScaled
        fillColor: tempHover.hovered ? Theme.glassFillElevated : Theme.glassFill
        borderColor: Theme.isDark
            ? (tempHover.hovered
                ? card.statusColor
                : Qt.rgba(card.statusColor.r, card.statusColor.g, card.statusColor.b, 0.45))
            : (tempHover.hovered ? Theme.glassBorderHover : Theme.glassBorder)
        shadowColor: (tempHover.hovered || card.isDanger) ? card.statusGlow : Theme.glassShadow
        hovered: tempHover.hovered
    }

    // Soft pulsing outer glow ring when critical (respects Theme.reduceMotion)
    Rectangle {
        id: dangerGlow
        z: -1
        anchors.fill: parent
        anchors.margins: -4
        radius: 24
        color: "transparent"
        border.width: 2
        border.color: Theme.statusCriticalGlow
        visible: card.isDanger
        opacity: Theme.reduceMotion ? 0.8 : 0.45

        SequentialAnimation on opacity {
            running: card.isDanger && !Theme.reduceMotion
            loops: Animation.Infinite
            NumberAnimation { to: 1.0; duration: 650; easing.type: Easing.InOutSine }
            NumberAnimation { to: 0.25; duration: 650; easing.type: Easing.InOutSine }
        }
    }

    Column {
        anchors.fill: parent
        anchors.margins: Theme.cardPad
        spacing: 4

        Row {
            width: parent.width
            Text {
                text: card.bladeName.toUpperCase()
                color: Theme.textSecondary
                font.family: Theme.fontSans
                font.pixelSize: Theme.typeLabel
                font.weight: Theme.weightLabel
                font.letterSpacing: Theme.spacingLabel
                width: parent.width - badge.width
            }
            Rectangle {
                id: badge
                width: label.implicitWidth + 16; height: 20; radius: 10
                color: card.statusBg
                border.width: 1
                border.color: Qt.rgba(card.statusColor.r, card.statusColor.g, card.statusColor.b, 0.45)
                Behavior on color { ColorAnimation { duration: Theme.durationSlow; easing.type: Theme.easingOut } }
                Text {
                    id: label
                    anchors.centerIn: parent
                    text: card.statusText
                    color: card.statusColor
                    font.pixelSize: 10
                    font.bold: true
                }
            }
        }

        Text {
            text: card.shown.toFixed(1) + " \u00B0C"
            color: (!Theme.isDark && !card.isDanger && !card.isWarn) ? Theme.bladeTempBlue : card.statusColor
            font.family: Theme.isDark ? Theme.fontMono : Theme.fontSans
            font.pixelSize: Theme.typeValue
            font.weight: Theme.weightValue
            font.letterSpacing: Theme.spacingValue
            Behavior on color { ColorAnimation { duration: Theme.durationNormal; easing.type: Theme.easingOut } }
        }

        Rectangle {                                         // level bar
            width: parent.width
            height: Theme.isDark ? 6 : 8
            radius: Theme.isDark ? 3 : 4
            color: Theme.isDark ? "#26FFFFFF" : Theme.bladeBarTrack

            Rectangle {
                height: parent.height
                radius: Theme.isDark ? 3 : 4
                width: parent.width * Math.min(1, Math.max(0, card.shown / card.maxScale))
                color: Theme.isDark ? card.statusColor : ((card.isDanger || card.isWarn) ? card.statusColor : Theme.bladeBarEnd)
                Behavior on color { ColorAnimation { duration: Theme.durationSlow; easing.type: Theme.easingOut } }

                Rectangle {
                    visible: !Theme.isDark && !card.isDanger && !card.isWarn
                    anchors.fill: parent
                    radius: parent.radius
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: Theme.bladeBarStart }
                        GradientStop { position: 1.0; color: Theme.bladeBarEnd }
                    }
                }
            }
        }
    }
}

