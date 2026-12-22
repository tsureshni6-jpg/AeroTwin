import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import ".."

Rectangle {
    id: metricCard

    property string title: ""
    property string value: ""
    property string subtitle: ""
    property string tooltipText: ""
    property string statusText: ""    // e.g. "PASS"
    property var detailRows: []       // optional [{label, value}] instead of big value

    Layout.fillWidth: true
    implicitHeight: 128

    radius: Theme.radiusCard
    gradient: Gradient {
        GradientStop { position: 0.0; color: Theme.cardSurfaceTop }
        GradientStop { position: 1.0; color: Theme.cardSurfaceBottom }
    }
    border.width: 1
    border.color: cardHover.hovered ? Theme.cardBorderHover : Theme.cardBorder

    Behavior on border.color { ColorAnimation { duration: Theme.durationNormal; easing.type: Theme.easingOut } }

    // Hover lift (-2 px)
    transform: Translate {
        y: (cardHover.hovered && !Theme.reduceMotion) ? -2 : 0
        Behavior on y { NumberAnimation { duration: Theme.durationNormal; easing.type: Theme.easingOut } }
    }

    // Soft growing shadow layer on hover
    Rectangle {
        z: -1
        anchors.fill: parent
        anchors.topMargin: cardHover.hovered ? 8 : 3
        anchors.bottomMargin: cardHover.hovered ? -8 : -3
        anchors.leftMargin: cardHover.hovered ? -2 : 1
        anchors.rightMargin: cardHover.hovered ? -2 : 1
        radius: Theme.radiusCard + (cardHover.hovered ? 2 : 0)
        color: cardHover.hovered ? Theme.shadowMedium : Theme.shadowSoft
        opacity: cardHover.hovered ? 0.85 : 0.45

        Behavior on anchors.topMargin { NumberAnimation { duration: Theme.durationNormal; easing.type: Theme.easingOut } }
        Behavior on anchors.bottomMargin { NumberAnimation { duration: Theme.durationNormal; easing.type: Theme.easingOut } }
        Behavior on opacity { NumberAnimation { duration: Theme.durationNormal; easing.type: Theme.easingOut } }
        Behavior on color { ColorAnimation { duration: Theme.durationNormal; easing.type: Theme.easingOut } }
    }

    // 1 px inner translucent glass border + subtle border glow on hover
    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: Math.max(0, Theme.radiusCard - 1)
        color: "transparent"
        border.width: 1
        border.color: cardHover.hovered ? Theme.glowCyan : Theme.cardInnerBorder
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

    HoverHandler {
        id: cardHover
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 6

        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            Text {
                text: metricCard.title
                color: Theme.textMuted
                font.family: Theme.fontSans
                font.pixelSize: 10
                font.weight: Font.DemiBold
                font.letterSpacing: 1.2
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            InfoBadge {
                visible: metricCard.tooltipText.length > 0
                tooltipText: metricCard.tooltipText
            }

            Item { Layout.fillWidth: true }

            Rectangle {
                visible: metricCard.statusText.length > 0
                height: 20
                implicitWidth: passRow.implicitWidth + 12
                radius: 5
                color: Theme.statusGreenBg
                border.width: 1
                border.color: Theme.statusGreenBorder

                Row {
                    id: passRow
                    anchors.centerIn: parent
                    spacing: 4

                    Rectangle {
                        width: 5
                        height: 5
                        radius: 2.5
                        color: Theme.statusGreen
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        text: metricCard.statusText
                        color: Theme.statusGreen
                        font.family: Theme.fontSans
                        font.pixelSize: 10
                        font.weight: Font.Bold
                    }
                }
            }
        }

        Item { Layout.fillHeight: true; visible: metricCard.detailRows.length === 0 }

        // Primary numeric KPI mode
        Text {
            visible: metricCard.detailRows.length === 0
            text: metricCard.value
            color: Theme.accentAmber
            font.family: Theme.fontDisplay
            font.pixelSize: 26
            font.weight: Font.Bold
            font.letterSpacing: -0.5
            Layout.fillWidth: true
            elide: Text.ElideRight
        }

        Text {
            visible: metricCard.detailRows.length === 0 && metricCard.subtitle.length > 0
            text: metricCard.subtitle
            color: Theme.textMuted
            font.family: Theme.fontSans
            font.pixelSize: 12
            Layout.fillWidth: true
            elide: Text.ElideRight
        }

        // Key-Value breakdown mode (used in ValidationPage PDE Residual & Boundary Errors)
        ColumnLayout {
            visible: metricCard.detailRows.length > 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 5

            Item { Layout.fillHeight: true }

            Repeater {
                model: metricCard.detailRows
                delegate: RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: modelData.label
                        color: Theme.textSecondary
                        font.family: Theme.fontSans
                        font.pixelSize: 12
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: modelData.value
                        color: Theme.accentAmber
                        font.family: Theme.fontMono
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                }
            }
        }
    }

    // Hover tooltip on the entire metric card
    ToolTip {
        visible: cardHover.hovered && metricCard.tooltipText.length > 0
        delay: 350
        timeout: 6000
        padding: 10
        y: -height - 6

        contentItem: Text {
            text: metricCard.tooltipText
            color: Theme.textPrimary
            font.family: Theme.fontSans
            font.pixelSize: 12
            wrapMode: Text.WordWrap
            width: Math.min(implicitWidth, 230)
        }

        background: Rectangle {
            color: Theme.tooltipBg
            border.color: Theme.tooltipBorder
            border.width: 1
            radius: 8
        }
    }
}
