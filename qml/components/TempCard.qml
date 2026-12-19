import QtQuick

Rectangle {
    id: card
    property string bladeName: "Blade 01"
    property real temperature: 0
    property real warnLimit: 75
    property real dangerLimit: 90
    property real maxScale: 120

    readonly property bool isDanger: shown >= dangerLimit
    readonly property bool isWarn: shown >= warnLimit && !isDanger
    readonly property color statusColor: isDanger ? "#FF4D6D" : (isWarn ? "#FFC247" : "#22D39B")
    readonly property string statusText: isDanger ? "DANGER" : (isWarn ? "HIGH" : "NORMAL")

    property real shown: temperature                       // smooth number on screen
    Behavior on shown { NumberAnimation { duration: 700; easing.type: Easing.InOutQuad } }

    implicitHeight: 128
    radius: 16
    color: "#14FFFFFF"
    border.width: 1
    border.color: Qt.rgba(statusColor.r, statusColor.g, statusColor.b, 0.6)
    Behavior on border.color { ColorAnimation { duration: 400 } }

    Column {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 6

        Row {
            width: parent.width
            Text {
                text: card.bladeName.toUpperCase()
                color: "#9AA6D6"
                font.pixelSize: 11
                font.bold: true
                font.letterSpacing: 1.2
                width: parent.width - badge.width
            }
            Rectangle {
                id: badge
                width: label.implicitWidth + 16; height: 20; radius: 10
                color: Qt.rgba(card.statusColor.r, card.statusColor.g, card.statusColor.b, 0.2)
                Behavior on color { ColorAnimation { duration: 400 } }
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
            font.pixelSize: 28
            font.bold: true
            Behavior on color { ColorAnimation { duration: 400 } }
        }

        Rectangle {                                         // level bar
            width: parent.width; height: 6; radius: 3; color: "#26FFFFFF"
            Rectangle {
                height: parent.height; radius: 3
                width: parent.width * Math.min(1, Math.max(0, card.shown / card.maxScale))
                color: card.statusColor
                Behavior on color { ColorAnimation { duration: 400 } }
            }
        }
    }

    SequentialAnimation on opacity {                        // gentle pulse in danger
        running: card.isDanger
        loops: Animation.Infinite
        NumberAnimation { to: 0.65; duration: 450 }
        NumberAnimation { to: 1.0; duration: 450 }
    }
    onIsDangerChanged: if (!isDanger) opacity = 1
}

