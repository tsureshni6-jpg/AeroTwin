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
    property int cardPadding: 18

    color: Theme.cardBg
    radius: 12
    border.width: 1
    border.color: Theme.cardBorder
    clip: true

    implicitWidth: 200
    implicitHeight: innerCol.implicitHeight + cardPadding * 2

    Behavior on color { ColorAnimation { duration: 150 } }
    Behavior on border.color { ColorAnimation { duration: 150 } }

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
                font.pixelSize: 11
                font.weight: Font.DemiBold
                font.letterSpacing: 0.7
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
