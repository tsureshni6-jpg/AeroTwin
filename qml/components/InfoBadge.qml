import QtQuick
import QtQuick.Controls.Basic
import ".."

Item {
    id: root

    property string tooltipText: ""
    property int size: 15

    implicitWidth: size
    implicitHeight: size

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: "transparent"
        border.width: 1
        border.color: hoverHandler.hovered ? Theme.accentCyan : Theme.textMuted

        Text {
            anchors.centerIn: parent
            text: "i"
            color: hoverHandler.hovered ? Theme.accentCyan : Theme.textMuted
            font.family: Theme.fontSans
            font.pixelSize: 10
            font.weight: Font.DemiBold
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
