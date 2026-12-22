import QtQuick
import QtQuick.Layouts
import ".."

Rectangle {
    id: btn

    property string label: ""
    property string iconType: "home" // home, waves, bars, trend, download, sparkle
    property bool active: false

    signal clicked()

    Layout.fillWidth: true
    Layout.preferredHeight: label.indexOf("\n") !== -1 ? 54 : 42
    radius: 21

    color: active
        ? Theme.navActiveBg
        : (mouseArea.containsMouse ? Theme.navHoverBg : "transparent")
    border.width: 1
    border.color: active
        ? Theme.navActiveBorder
        : (mouseArea.containsMouse ? Theme.glowCyan : "transparent")

    Behavior on color { ColorAnimation { duration: Theme.durationNormal; easing.type: Theme.easingOut } }
    Behavior on border.color { ColorAnimation { duration: Theme.durationFast; easing.type: Theme.easingOut } }

    // Soft hover lift (subtle -1 px on pill)
    transform: Translate {
        y: (mouseArea.containsMouse && !active && !Theme.reduceMotion) ? -1 : 0
        Behavior on y { NumberAnimation { duration: Theme.durationFast; easing.type: Theme.easingOut } }
    }

    // Left vertical sliding cyan accent indicator when active
    Rectangle {
        width: 3
        height: btn.active ? 18 : 6
        radius: 1.5
        color: Theme.navIndicator
        opacity: btn.active ? 1.0 : 0.0
        anchors.left: parent.left
        anchors.leftMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: btn.active ? 0 : 8

        Behavior on height { NumberAnimation { duration: Theme.durationNormal; easing.type: Theme.easingOut } }
        Behavior on opacity { NumberAnimation { duration: Theme.durationNormal; easing.type: Theme.easingOut } }
        Behavior on anchors.verticalCenterOffset { NumberAnimation { duration: Theme.durationNormal; easing.type: Theme.easingOut } }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 18
        anchors.rightMargin: 12
        spacing: 11

        Canvas {
            id: iconCanvas
            Layout.preferredWidth: 16
            Layout.preferredHeight: 16
            Layout.alignment: Qt.AlignVCenter
            scale: (mouseArea.containsMouse && !Theme.reduceMotion) ? 1.12 : 1.0

            Behavior on scale { NumberAnimation { duration: Theme.durationFast; easing.type: Theme.easingOut } }

            property color strokeColor: btn.active
                ? (Theme.isDark ? "#93C5FD" : Theme.navActiveText)
                : (mouseArea.containsMouse ? Theme.textPrimary : Theme.textSecondary)

            onStrokeColorChanged: requestPaint()
            Component.onCompleted: requestPaint()

            onPaint: {
                var ctx = getContext("2d")
                ctx.reset()
                ctx.strokeStyle = strokeColor
                ctx.fillStyle = strokeColor
                ctx.lineWidth = 1.5
                ctx.lineCap = "round"
                ctx.lineJoin = "round"

                if (btn.iconType === "home") {
                    ctx.beginPath()
                    ctx.moveTo(2.5, 7.5)
                    ctx.lineTo(8, 2.5)
                    ctx.lineTo(13.5, 7.5)
                    ctx.stroke()
                    ctx.beginPath()
                    ctx.moveTo(4, 6.5)
                    ctx.lineTo(4, 13.5)
                    ctx.lineTo(12, 13.5)
                    ctx.lineTo(12, 6.5)
                    ctx.stroke()
                    ctx.beginPath()
                    ctx.rect(6.7, 9.5, 2.6, 4)
                    ctx.stroke()
                } else if (btn.iconType === "waves") {
                    for (var w = 0; w < 3; w++) {
                        var yy = 4.5 + w * 3.5
                        ctx.beginPath()
                        ctx.moveTo(2, yy)
                        ctx.bezierCurveTo(5, yy - 2, 6, yy + 2, 8, yy)
                        ctx.bezierCurveTo(10, yy - 2, 11, yy + 2, 14, yy)
                        ctx.stroke()
                    }
                } else if (btn.iconType === "bars") {
                    ctx.fillRect(2.5, 8.5, 2.5, 5)
                    ctx.fillRect(6.75, 4.5, 2.5, 9)
                    ctx.fillRect(11, 6.5, 2.5, 7)
                } else if (btn.iconType === "trend") {
                    ctx.beginPath()
                    ctx.moveTo(2, 12.5)
                    ctx.lineTo(6, 7.5)
                    ctx.lineTo(9.5, 9.5)
                    ctx.lineTo(14, 3.5)
                    ctx.stroke()
                } else if (btn.iconType === "download") {
                    ctx.beginPath()
                    ctx.moveTo(8, 2.5)
                    ctx.lineTo(8, 10)
                    ctx.moveTo(5, 7.5)
                    ctx.lineTo(8, 10.5)
                    ctx.lineTo(11, 7.5)
                    ctx.moveTo(3, 13.5)
                    ctx.lineTo(13, 13.5)
                    ctx.stroke()
                } else if (btn.iconType === "sparkle") {
                    // Main 4-point star
                    ctx.beginPath()
                    ctx.moveTo(9, 2)
                    ctx.quadraticCurveTo(9, 7, 14, 7)
                    ctx.quadraticCurveTo(9, 7, 9, 12)
                    ctx.quadraticCurveTo(9, 7, 4, 7)
                    ctx.quadraticCurveTo(9, 7, 9, 2)
                    ctx.stroke()
                    // Small accent cross
                    ctx.beginPath()
                    ctx.moveTo(3.5, 11.5)
                    ctx.lineTo(3.5, 14.5)
                    ctx.moveTo(2, 13)
                    ctx.lineTo(5, 13)
                    ctx.stroke()
                }
            }
        }

        Text {
            Layout.fillWidth: true
            text: btn.label
            color: btn.active
                ? Theme.navActiveText
                : (mouseArea.containsMouse ? Theme.textPrimary : Theme.textSecondary)
            font.family: Theme.fontSans
            font.pixelSize: 13
            font.weight: btn.active ? Font.DemiBold : Font.Normal
            lineHeight: 1.15
            elide: Text.ElideRight
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: btn.clicked()
    }
}
