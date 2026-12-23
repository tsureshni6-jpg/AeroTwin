import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Effects
import QtQuick.Layouts
import ".."

Item {
    id: metricCard

    property string title: ""
    property string value: ""
    property string subtitle: ""
    property string tooltipText: ""
    property string statusText: ""    // e.g. "PASS"
    property var detailRows: []       // optional [{label, value}] instead of big value
    property color lightGradStart: Theme.metricBlueStart
    property color lightGradEnd: Theme.metricBlueEnd
    property bool useLightGradient: false

    Layout.fillWidth: true
    implicitHeight: Theme.metricCardHeight

    // Hover lift (-3 px) + subtle press feedback
    scale: (cardTap.pressed && !Theme.reduceMotion) ? 0.985 : 1.0
    Behavior on scale { NumberAnimation { duration: Theme.durationFast; easing.type: Theme.easingOut } }
    transform: Translate {
        y: (cardHover.hovered && !Theme.reduceMotion) ? -3 : 0
        Behavior on y { NumberAnimation { duration: Theme.durationNormal; easing.type: Theme.easingOut } }
    }

    GlassPanel {
        anchors.fill: parent
        radius: Theme.radiusCardScaled
        fillColor: cardHover.hovered ? Theme.glassFillElevated : Theme.glassFill
        borderColor: cardHover.hovered ? (Theme.isDark ? Theme.accentPrimary : Theme.glassBorderHover) : Theme.glassBorder
        shadowColor: cardHover.hovered ? Theme.glowCyan : Theme.glassShadow
        hovered: cardHover.hovered
    }

    HoverHandler {
        id: cardHover
    }
    TapHandler {
        id: cardTap
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theme.cardPad
        spacing: 4

        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            Text {
                text: metricCard.title
                color: Theme.textMuted
                font.family: Theme.fontSans
                font.pixelSize: Theme.typeLabel
                font.weight: Theme.weightLabel
                font.letterSpacing: Theme.spacingLabel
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
                color: Theme.statusNormalBg
                border.width: 1
                border.color: Theme.statusNormalBorder

                Row {
                    id: passRow
                    anchors.centerIn: parent
                    spacing: 4

                    Rectangle {
                        width: 5
                        height: 5
                        radius: 2.5
                        color: Theme.statusNormal
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        text: metricCard.statusText
                        color: Theme.statusNormal
                        font.family: Theme.fontSans
                        font.pixelSize: 10
                        font.weight: Font.Bold
                    }
                }
            }
        }

        Item { Layout.fillHeight: true; visible: metricCard.detailRows.length === 0 }

        // Primary numeric KPI mode (JetBrains Mono in dark mode; vibrant gradient in light mode)
        Item {
            visible: metricCard.detailRows.length === 0
            Layout.fillWidth: true
            implicitHeight: valueLabel.implicitHeight

            Text {
                id: valueLabel
                anchors.left: parent.left
                anchors.right: parent.right
                text: metricCard.value
                color: Theme.isDark ? Theme.accentAmber : metricCard.lightGradStart
                font.family: Theme.isDark ? Theme.fontMono : Theme.fontSans
                font.pixelSize: Theme.typeValue
                font.weight: Theme.weightValue
                font.letterSpacing: Theme.spacingValue
                elide: Text.ElideRight
                visible: Theme.isDark || !metricCard.useLightGradient
            }

            // Light-mode gradient text mask
            Item {
                visible: !Theme.isDark && metricCard.useLightGradient
                width: Math.min(parent.width, gradValueMaskText.implicitWidth + 2)
                height: gradValueMaskText.implicitHeight

                Text {
                    id: gradValueMaskText
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: metricCard.width - Theme.cardPad * 2
                    text: metricCard.value
                    color: Theme.onAccentText
                    font.family: Theme.fontSans
                    font.pixelSize: Theme.typeValue
                    font.weight: Theme.weightValue
                    font.letterSpacing: Theme.spacingValue
                    elide: Text.ElideRight
                    layer.enabled: !Theme.isDark && metricCard.useLightGradient
                    visible: false
                }

                Rectangle {
                    id: gradValueFill
                    anchors.fill: parent
                    visible: false
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: metricCard.lightGradStart }
                        GradientStop { position: 1.0; color: metricCard.lightGradEnd }
                    }
                }

                MultiEffect {
                    anchors.fill: parent
                    source: gradValueFill
                    maskEnabled: true
                    maskSource: gradValueMaskText
                    maskThresholdMin: 0.05
                    maskSpreadAtMin: 0.15
                }
            }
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
