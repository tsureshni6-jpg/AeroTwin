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
    implicitHeight: 122

    color: Theme.cardBg
    radius: 12
    border.width: 1
    border.color: cardHover.hovered ? Theme.cardBorderHover : Theme.cardBorder

    Behavior on color { ColorAnimation { duration: 140 } }
    Behavior on border.color { ColorAnimation { duration: 140 } }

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
                font.pixelSize: 11
                font.weight: Font.DemiBold
                font.letterSpacing: 0.6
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
            font.family: Theme.fontMono
            font.pixelSize: 22
            font.weight: Font.Bold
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
