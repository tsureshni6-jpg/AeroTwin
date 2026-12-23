import QtQuick
import ".."

Item {
    id: orb

    property string assistantState: "OFF" // OFF | WAKE_LISTENING | GREETING | LISTENING | PROCESSING | SPEAKING
    property real orbSize: 96
    signal clicked()

    implicitWidth: Math.max(orbSize + 28, stateLabel.implicitWidth + 12)
    implicitHeight: orbSize + 44

    readonly property bool isOff: assistantState === "OFF"
    readonly property bool isWake: assistantState === "WAKE_LISTENING"
    readonly property bool isListening: assistantState === "LISTENING"
    readonly property bool isProcessing: assistantState === "PROCESSING"
    readonly property bool isSpeaking: assistantState === "SPEAKING" || assistantState === "GREETING"

    readonly property color stateColor: isListening
        ? Theme.accentPrimary
        : (isProcessing
            ? Theme.statusWarning
            : (isSpeaking
                ? Theme.statusNormal
                : (isWake ? Theme.accentSecondary : Theme.textMuted)))

    readonly property string stateText: isListening
        ? "Listening..."
        : (isProcessing
            ? "Thinking..."
            : (isSpeaking
                ? "Speaking..."
                : (isWake ? "Say Hey Aero" : "Mic Off")))

    Item {
        id: orbWrap
        width: orb.orbSize
        height: orb.orbSize
        anchors.top: parent.top
        anchors.topMargin: 8
        anchors.horizontalCenter: parent.horizontalCenter

        // Ambient glow halo (slow breathing in WAKE_LISTENING, bright pulse in LISTENING)
        Rectangle {
            id: outerRing
            anchors.centerIn: parent
            width: orb.orbSize
            height: orb.orbSize
            radius: width / 2
            color: orb.isListening ? Qt.rgba(orb.stateColor.r, orb.stateColor.g, orb.stateColor.b, 0.22) : "transparent"
            border.width: orb.isListening ? 2.5 : 1.5
            border.color: orb.stateColor
            opacity: orb.isOff ? 0.35 : (orb.isWake ? 0.45 : 0.85)
            scale: 1.0

            Behavior on border.color { ColorAnimation { duration: Theme.durationNormal } }

            // Slow breathing for wake-listening
            SequentialAnimation on scale {
                running: orb.isWake && !Theme.reduceMotion
                loops: Animation.Infinite
                NumberAnimation { to: 1.12; duration: 1600; easing.type: Easing.InOutSine }
                NumberAnimation { to: 0.98; duration: 1600; easing.type: Easing.InOutSine }
            }

            // Bright pulsing ring for active listening
            ParallelAnimation {
                running: orb.isListening && !Theme.reduceMotion
                loops: Animation.Infinite
                NumberAnimation { target: outerRing; property: "scale"; from: 1.0; to: 1.32; duration: 950; easing.type: Easing.OutCubic }
                NumberAnimation { target: outerRing; property: "opacity"; from: 0.95; to: 0.08; duration: 950; easing.type: Easing.OutCubic }
            }
        }

        // Rotating arc for PROCESSING ("Thinking...")
        Canvas {
            id: spinArc
            visible: orb.isProcessing
            anchors.centerIn: parent
            width: orb.orbSize + 8
            height: orb.orbSize + 8
            property color arcColor: orb.stateColor
            onArcColorChanged: requestPaint()
            Component.onCompleted: requestPaint()

            onPaint: {
                var ctx = getContext("2d")
                ctx.reset()
                ctx.strokeStyle = arcColor
                ctx.lineWidth = 3
                ctx.lineCap = "round"
                ctx.beginPath()
                ctx.arc(width / 2, height / 2, width / 2 - 4, 0, Math.PI * 1.15)
                ctx.stroke()
            }

            RotationAnimation on rotation {
                running: orb.isProcessing && !Theme.reduceMotion
                loops: Animation.Infinite
                from: 0
                to: 360
                duration: 1100
            }
        }

        // Glass orb core
        Rectangle {
            id: core
            anchors.centerIn: parent
            width: orb.orbSize * 0.72
            height: orb.orbSize * 0.72
            radius: width / 2
            color: Qt.rgba(orb.stateColor.r, orb.stateColor.g, orb.stateColor.b, orb.isOff ? 0.14 : (Theme.isDark ? 0.28 : 0.22))
            border.width: 1.5
            border.color: Qt.rgba(orb.stateColor.r, orb.stateColor.g, orb.stateColor.b, orb.isOff ? 0.35 : 0.85)
            scale: (orbMouse.pressed && !Theme.reduceMotion) ? 0.93 : 1.0
            Behavior on scale { NumberAnimation { duration: Theme.durationFast; easing.type: Theme.easingOut } }
            Behavior on color { ColorAnimation { duration: Theme.durationNormal } }

            // Inner glowing core dot (IDLE / WAKE / LISTENING / PROCESSING)
            Rectangle {
                visible: !orb.isSpeaking
                anchors.centerIn: parent
                width: orb.orbSize * (orb.isListening ? 0.30 : 0.22)
                height: width
                radius: width / 2
                color: orb.stateColor
                opacity: orb.isOff ? 0.45 : 0.95
                Behavior on width { NumberAnimation { duration: Theme.durationNormal } }
                Behavior on color { ColorAnimation { duration: Theme.durationNormal } }
            }

            // Animated waveform bars when SPEAKING / GREETING
            Row {
                visible: orb.isSpeaking
                anchors.centerIn: parent
                spacing: 4

                Repeater {
                    model: 5
                    delegate: Rectangle {
                        id: bar
                        required property int index
                        width: 4
                        radius: 2
                        anchors.verticalCenter: parent.verticalCenter
                        color: orb.stateColor
                        height: 10 + (index === 2 ? 14 : (index % 2 === 1 ? 8 : 2))

                        SequentialAnimation on height {
                            running: orb.isSpeaking && !Theme.reduceMotion
                            loops: Animation.Infinite
                            PauseAnimation { duration: bar.index * 90 }
                            NumberAnimation { to: 28 - Math.abs(bar.index - 2) * 5; duration: 240; easing.type: Easing.InOutSine }
                            NumberAnimation { to: 8; duration: 240; easing.type: Easing.InOutSine }
                        }
                    }
                }
            }
        }

        MouseArea {
            id: orbMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: orb.clicked()
        }
    }

    // Clear state label beneath orb
    Text {
        id: stateLabel
        anchors.top: orbWrap.bottom
        anchors.topMargin: 10
        anchors.horizontalCenter: parent.horizontalCenter
        text: orb.stateText
        color: orb.stateColor
        font.family: Theme.fontSans
        font.pixelSize: Theme.typeCaption
        font.weight: Font.DemiBold
        font.letterSpacing: 0.4
    }
}
