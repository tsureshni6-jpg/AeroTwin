import QtQuick
import ".."

Rectangle {
    id: card
    property string bladeName: "Blade 01"
    property real temperature: 0
    property real warnLimit: 75
    property real dangerLimit: 90
    property real maxScale: 120

    readonly property bool isDanger: shown >= dangerLimit
    readonly property bool isWarn: shown >= warnLimit && !isDanger
    readonly property color statusColor: isDanger
        ? (Theme.isDark ? "#FF4D6D" : "#B91C1C")
        : (isWarn ? (Theme.isDark ? "#FFC247" : "#B45309") : (Theme.isDark ? "#22D39B" : Theme.statusGreen))
    readonly property string statusText: isDanger ? "DANGER" : (isWarn ? "HIGH" : "NORMAL")

    property real shown: temperature                       // smooth number on screen
    Behavior on shown { NumberAnimation { duration: Theme.durationSlow; easing.type: Theme.easingOut } }

    implicitHeight: 132
    radius: Theme.radiusCard
    gradient: Gradient {
        GradientStop { position: 0.0; color: Theme.cardSurfaceTop }
        GradientStop { position: 1.0; color: Theme.cardSurfaceBottom }
    }
    border.width: 1
    border.color: tempHover.hovered
        ? Qt.rgba(statusColor.r, statusColor.g, statusColor.b, Theme.isDark ? 0.85 : 0.9)
        : Qt.rgba(statusColor.r, statusColor.g, statusColor.b, Theme.isDark ? 0.45 : 0.6)
    Behavior on border.color { ColorAnimation { duration: Theme.durationNormal; easing.type: Theme.easingOut } }

    HoverHandler {
        id: tempHover
    }

    // Hover lift (-2 px)
    transform: Translate {
        y: (tempHover.hovered && !Theme.reduceMotion) ? -2 : 0
        Behavior on y { NumberAnimation { duration: Theme.durationNormal; easing.type: Theme.easingOut } }
    }

    // Soft growing shadow layer on hover
    Rectangle {
        z: -1
        anchors.fill: parent
        anchors.topMargin: tempHover.hovered ? 8 : 3
        anchors.bottomMargin: tempHover.hovered ? -8 : -3
        anchors.leftMargin: tempHover.hovered ? -2 : 1
        anchors.rightMargin: tempHover.hovered ? -2 : 1
        radius: Theme.radiusCard + (tempHover.hovered ? 2 : 0)
        color: tempHover.hovered ? Theme.shadowMedium : Theme.shadowSoft
        opacity: tempHover.hovered ? 0.85 : 0.45

        Behavior on anchors.topMargin { NumberAnimation { duration: Theme.durationNormal; easing.type: Theme.easingOut } }
        Behavior on anchors.bottomMargin { NumberAnimation { duration: Theme.durationNormal; easing.type: Theme.easingOut } }
        Behavior on opacity { NumberAnimation { duration: Theme.durationNormal; easing.type: Theme.easingOut } }
    }

    // Gentle pulsing danger glow ring ONLY when temperature is in danger
    Rectangle {
        id: dangerGlow
        z: -1
        anchors.fill: parent
        anchors.margins: -3
        radius: Theme.radiusCard + 3
        color: "transparent"
        border.width: 2
        border.color: Theme.glowRed
        visible: card.isDanger
        opacity: Theme.reduceMotion ? 0.8 : 0.45

        SequentialAnimation on opacity {
            running: card.isDanger && !Theme.reduceMotion
            loops: Animation.Infinite
            NumberAnimation { to: 1.0; duration: 400; easing.type: Theme.easingOut }
            NumberAnimation { to: 0.25; duration: 400; easing.type: Theme.easingOut }
        }
    }

    // 1 px inner translucent glass border + subtle border glow on hover
    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: Math.max(0, Theme.radiusCard - 1)
        color: "transparent"
        border.width: 1
        border.color: tempHover.hovered
            ? Qt.rgba(card.statusColor.r, card.statusColor.g, card.statusColor.b, 0.35)
            : Theme.cardInnerBorder
        Behavior on border.color { ColorAnimation { duration: Theme.durationNormal; easing.type: Theme.easingOut } }
    }

    // Soft top-left glass light hairline
    Rectangle {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: Theme.radiusCard
        anchors.rightMargin: Theme.radiusCard
        height: 1
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: Theme.cardHighlight }
            GradientStop { position: 0.6; color: "transparent" }
        }
    }

    Column {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 6

        Row {
            width: parent.width
            Text {
                text: card.bladeName.toUpperCase()
                color: Theme.textSecondary
                font.pixelSize: 11
                font.bold: true
                font.letterSpacing: 1.2
                width: parent.width - badge.width
            }
            Rectangle {
                id: badge
                width: label.implicitWidth + 16; height: 20; radius: 10
                color: Qt.rgba(card.statusColor.r, card.statusColor.g, card.statusColor.b, 0.2)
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
            color: card.statusColor
            font.family: Theme.fontDisplay
            font.pixelSize: 28
            font.bold: true
            Behavior on color { ColorAnimation { duration: Theme.durationNormal; easing.type: Theme.easingOut } }
        }

        Rectangle {                                         // level bar
            width: parent.width; height: 6; radius: 3; color: Theme.isDark ? "#26FFFFFF" : Theme.cardBorder
            Rectangle {
                height: parent.height; radius: 3
                width: parent.width * Math.min(1, Math.max(0, card.shown / card.maxScale))
                color: card.statusColor
                Behavior on color { ColorAnimation { duration: Theme.durationSlow; easing.type: Theme.easingOut } }
            }
        }
    }
}

