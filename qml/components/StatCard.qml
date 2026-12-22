import QtQuick
import QtQuick.Layouts
import ".."

Rectangle {
    id: card

    property string title: ""
    property string tooltipText: ""
    property string rightLabel: ""
    property color rightLabelColor: Theme.accentCyan
    property string statusBadge: ""
    property alias bodyContent: bodyContainer.data
    property alias headerExtra: headerRightSlot.data
    property int cardPadding: 20

    radius: Theme.radiusCard
    gradient: Gradient {
        GradientStop { position: 0.0; color: Theme.cardSurfaceTop }
        GradientStop { position: 1.0; color: Theme.cardSurfaceBottom }
    }
    border.width: 1
    border.color: statHover.hovered ? Theme.cardBorderHover : Theme.cardBorder
    clip: true

    implicitWidth: 200
    implicitHeight: innerCol.implicitHeight + cardPadding * 2

    Behavior on border.color { ColorAnimation { duration: Theme.durationNormal; easing.type: Theme.easingOut } }

    HoverHandler {
        id: statHover
    }

    // Hover lift (-2 px)
    transform: Translate {
        y: (statHover.hovered && !Theme.reduceMotion) ? -2 : 0
        Behavior on y { NumberAnimation { duration: Theme.durationNormal; easing.type: Theme.easingOut } }
    }

    // 1 px inner translucent glass border + subtle border glow on hover
    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: Math.max(0, Theme.radiusCard - 1)
        color: "transparent"
        border.width: 1
        border.color: statHover.hovered ? Theme.glowCyan : Theme.cardInnerBorder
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
            GradientStop { position: 0.55; color: "transparent" }
        }
    }

    ColumnLayout {
        id: innerCol
        anchors.fill: parent
        anchors.margins: card.cardPadding
        spacing: 12

        // Optional header bar
        RowLayout {
            Layout.fillWidth: true
            visible: card.title.length > 0 || card.statusBadge.length > 0 || card.rightLabel.length > 0
            spacing: 8

            Text {
                visible: card.title.length > 0
                text: card.title
                color: Theme.textMuted
                font.family: Theme.fontSans
                font.pixelSize: 10
                font.weight: Font.DemiBold
                font.letterSpacing: 1.2
            }

            InfoBadge {
                visible: card.tooltipText.length > 0
                tooltipText: card.tooltipText
            }

            Item { Layout.fillWidth: true }

            Item {
                id: headerRightSlot
                implicitWidth: childrenRect.width
                implicitHeight: childrenRect.height
            }

            Text {
                visible: card.rightLabel.length > 0
                text: card.rightLabel
                color: card.rightLabelColor
                font.family: Theme.fontSans
                font.pixelSize: 12
                font.weight: Font.Medium
            }

            Rectangle {
                visible: card.statusBadge.length > 0
                height: 22
                implicitWidth: badgeRow.implicitWidth + 16
                radius: 11
                color: Theme.statusGreenBg
                border.width: 1
                border.color: Theme.statusGreenBorder

                Row {
                    id: badgeRow
                    anchors.centerIn: parent
                    spacing: 5

                    Rectangle {
                        width: 5
                        height: 5
                        radius: 2.5
                        color: Theme.statusGreen
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        text: card.statusBadge
                        color: Theme.statusGreen
                        font.family: Theme.fontSans
                        font.pixelSize: 10
                        font.weight: Font.Bold
                        font.letterSpacing: 0.5
                    }
                }
            }
        }

        Item {
            id: bodyContainer
            Layout.fillWidth: true
            Layout.fillHeight: true
            implicitWidth: children.length > 0 ? children[0].implicitWidth : 0
            implicitHeight: children.length > 0 ? children[0].implicitHeight : 0
        }
    }
}
