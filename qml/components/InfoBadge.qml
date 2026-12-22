import QtQuick
import QtQuick.Controls.Basic
import ".."

Item {
    id: root

    property string tooltipText: ""
    property int size: 15

    implicitWidth: size
    implicitHeight: size

    // Soft cyan glow on hover
    Rectangle {
        anchors.centerIn: parent
        width: root.size + 8
        height: root.size + 8
        radius: width / 2
        color: Theme.glowCyan
        opacity: hoverHandler.hovered ? 0.75 : 0.0
        Behavior on opacity { NumberAnimation { duration: Theme.durationFast; easing.type: Theme.easingOut } }
    }

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: "transparent"
        border.width: 1
        border.color: hoverHandler.hovered ? Theme.accentCyan : Theme.textMuted
        scale: (hoverHandler.hovered && !Theme.reduceMotion) ? 1.12 : 1.0

        Behavior on border.color { ColorAnimation { duration: Theme.durationFast; easing.type: Theme.easingOut } }
        Behavior on scale { NumberAnimation { duration: Theme.durationFast; easing.type: Theme.easingOut } }

        Text {
            anchors.centerIn: parent
            text: "i"
            color: hoverHandler.hovered ? Theme.accentCyan : Theme.textMuted
            font.family: Theme.fontSans
            font.pixelSize: 10
            font.weight: Font.DemiBold
            Behavior on color { ColorAnimation { duration: Theme.durationFast; easing.type: Theme.easingOut } }
        }
    }

    HoverHandler {
        id: hoverHandler
        cursorShape: Qt.PointingHandCursor
    }

    ToolTip {
        visible: hoverHandler.hovered && root.tooltipText.length > 0
        delay: 150
        timeout: 6000
        text: root.tooltipText
        padding: 10

        contentItem: Text {
            text: root.tooltipText
            color: Theme.textPrimary
            font.family: Theme.fontSans
            font.pixelSize: 12
            wrapMode: Text.WordWrap
            maximumLineCount: 4
            width: Math.min(implicitWidth, 240)
        }

        background: Rectangle {
            color: Theme.tooltipBg
            border.color: Theme.tooltipBorder
            border.width: 1
            radius: 8
        }
    }
}
