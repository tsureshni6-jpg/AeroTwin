import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import ".."

Item {
    id: card

    property string title: ""
    property string tooltipText: ""
    property string rightLabel: ""
    property color rightLabelColor: Theme.accentCyan
    property string statusBadge: ""
    property string statusBadgeTone: "normal"   // "normal" | "warning" | "critical"
    property string statusBadgeTooltip: ""
    property alias bodyContent: bodyContainer.data
    property alias headerExtra: headerRightSlot.data
    property int cardPadding: Theme.cardPad

    implicitWidth: 200
    implicitHeight: innerCol.implicitHeight + cardPadding * 2

    HoverHandler {
        id: statHover
    }

    // Hover lift (-2 px)
    transform: Translate {
        y: (statHover.hovered && !Theme.reduceMotion) ? -2 : 0
        Behavior on y { NumberAnimation { duration: Theme.durationNormal; easing.type: Theme.easingOut } }
    }

    GlassPanel {
        anchors.fill: parent
        radius: Theme.radiusCardScaled
        fillColor: statHover.hovered ? Theme.glassFillElevated : Theme.glassFill
        borderColor: statHover.hovered ? Theme.glassBorderHover : Theme.glassBorder
        shadowColor: statHover.hovered ? Theme.glowCyan : Theme.glassShadow
        hovered: statHover.hovered
    }

    ColumnLayout {
        id: innerCol
        anchors.fill: parent
        anchors.margins: card.cardPadding
        spacing: 8

        // Optional header bar
        RowLayout {
            Layout.fillWidth: true
            visible: card.title.length > 0 || card.statusBadge.length > 0 || card.rightLabel.length > 0
            spacing: 8

            Text {
                visible: card.title.length > 0
                Layout.fillWidth: false
                Layout.minimumWidth: 0
                Layout.maximumWidth: Math.max(60, card.width - card.cardPadding * 2 - 120)
                elide: Text.ElideRight
                text: card.title
                color: Theme.textMuted
                font.family: Theme.fontSans
                font.pixelSize: Theme.typeLabel
                font.weight: Theme.weightLabel
                font.letterSpacing: Theme.spacingLabel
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
                Layout.maximumWidth: Math.max(80, card.width * 0.45)
                elide: Text.ElideRight
                text: card.rightLabel
                color: card.rightLabelColor
                font.family: Theme.fontSans
                font.pixelSize: 12
                font.weight: Font.Medium
            }

            Rectangle {
                id: badgeRect
                visible: card.statusBadge.length > 0
                height: 22
                implicitWidth: badgeRow.implicitWidth + 16
                radius: 11
                color: card.statusBadgeTone === "warning" ? Theme.statusWarningBg
                     : (card.statusBadgeTone === "critical" ? Theme.statusCriticalBg : Theme.statusNormalBg)
                border.width: 1
                border.color: card.statusBadgeTone === "warning" ? Theme.statusWarningBorder
                            : (card.statusBadgeTone === "critical" ? Theme.statusCriticalBorder : Theme.statusNormalBorder)

                Row {
                    id: badgeRow
                    anchors.centerIn: parent
                    spacing: 5

                    Rectangle {
                        width: 5
                        height: 5
                        radius: 2.5
                        color: card.statusBadgeTone === "warning" ? Theme.statusWarning
                             : (card.statusBadgeTone === "critical" ? Theme.statusCritical : Theme.statusNormal)
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        text: card.statusBadge
                        color: card.statusBadgeTone === "warning" ? Theme.statusWarning
                             : (card.statusBadgeTone === "critical" ? Theme.statusCritical : Theme.statusNormal)
                        font.family: Theme.fontSans
                        font.pixelSize: 10
                        font.weight: Font.Bold
                        font.letterSpacing: 0.5
                    }
                }

                HoverHandler {
                    id: badgeHover
                    cursorShape: card.statusBadgeTooltip.length > 0 ? Qt.PointingHandCursor : Qt.ArrowCursor
                }

                ToolTip {
                    visible: badgeHover.hovered && card.statusBadgeTooltip.length > 0
                    delay: 150
                    timeout: 8000
                    padding: 10
                    y: badgeRect.height + 6

                    contentItem: Text {
                        text: card.statusBadgeTooltip
                        color: Theme.textPrimary
                        font.family: Theme.fontSans
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                        width: Math.min(implicitWidth, 260)
                    }

                    background: Rectangle {
                        color: Theme.tooltipBg
                        border.color: Theme.tooltipBorder
                        border.width: 1
                        radius: 8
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
