import QtQuick
import QtQuick.Layouts
import ".."

Item {
    id: companion

    // Public API: "ready" | "listening" | "thinking" | "speaking"
    property string state: "ready"
    property bool compact: false
    property bool minimized: false

    readonly property bool hasVoiceAssistant: (typeof voiceAssistant !== "undefined" && voiceAssistant !== null)
    readonly property bool hasAssistantEngine: (typeof assistantEngine !== "undefined" && assistantEngine !== null)

    readonly property string stateLabel: {
        if (state === "listening") return "Listening"
        if (state === "thinking") return "Thinking"
        if (state === "speaking") return "Speaking"
        return "Ready"
    }

    readonly property color stateAccent: {
        if (state === "listening") return Theme.isDark ? "#22D3EE" : "#0EA5E9"
        if (state === "thinking") return Theme.isDark ? "#C084FC" : "#7C3AED"
        if (state === "speaking") return Theme.isDark ? "#2DD4BF" : "#0B6950"
        return Theme.isDark ? "#38BDF8" : "#1C8CE6"
    }

    readonly property real robotScale: compact ? 0.72 : 0.92
    implicitWidth: minimized ? (askBtnWrap.width + 4) : (compact ? 170 : 210)
    implicitHeight: minimized ? (askBtnWrap.height + 4) : (compact ? 116 : 148)

    function mapVoiceState(raw) {
        var s = String(raw || "").toUpperCase()
        if (s === "LISTENING") return "listening"
        if (s === "THINKING" || s === "PROCESSING") return "thinking"
        if (s === "SPEAKING" || s === "GREETING") return "speaking"
        return "ready"
    }

    function openAssistant() {
        AppState.currentPage = 5
    }

    Connections {
        target: companion.hasVoiceAssistant ? voiceAssistant : null
        ignoreUnknownSignals: true
        function onStateChanged(st) {
            companion.state = companion.mapVoiceState(st)
        }
    }

    Connections {
        target: companion.hasAssistantEngine ? assistantEngine : null
        ignoreUnknownSignals: true
        function onBusyChanged() {
            if (companion.hasAssistantEngine && assistantEngine.busy) {
                companion.state = "thinking"
            } else if (companion.state === "thinking") {
                companion.state = "ready"
            }
        }
        function onAnswerReady(text) {
            if (companion.state === "thinking") {
                companion.state = "ready"
            }
        }
    }

    Component.onCompleted: {
        if (hasVoiceAssistant && voiceAssistant.state) {
            state = mapVoiceState(voiceAssistant.state)
        } else if (hasAssistantEngine && typeof assistantEngine.busy === "boolean" && assistantEngine.busy) {
            state = "thinking"
        }
    }

    // Internal animation properties
    property real floatY: 0
    property real eyeBlink: 1.0
    property real scanX: 0
    property real ringPulse: 1.0
    property real speakBar0: 0.45
    property real speakBar1: 0.85
    property real speakBar2: 0.55

    // Gentle floating animation (ready & general life)
    SequentialAnimation on floatY {
        running: !Theme.reduceMotion && companion.visible
        loops: Animation.Infinite
        NumberAnimation { to: -5; duration: 1800; easing.type: Easing.InOutSine }
        NumberAnimation { to: 2; duration: 1800; easing.type: Easing.InOutSine }
    }

    // Periodic blink when ready
    SequentialAnimation on eyeBlink {
        running: !Theme.reduceMotion && companion.visible && (companion.state === "ready" || companion.state === "listening")
        loops: Animation.Infinite
        PauseAnimation { duration: 2800 }
        NumberAnimation { to: 0.12; duration: 90; easing.type: Easing.OutQuad }
        NumberAnimation { to: 1.0; duration: 130; easing.type: Easing.OutQuad }
    }

    // Thinking eye scan left and right
    SequentialAnimation on scanX {
        running: !Theme.reduceMotion && companion.visible && companion.state === "thinking"
        loops: Animation.Infinite
        NumberAnimation { to: -5; duration: 480; easing.type: Easing.InOutSine }
        NumberAnimation { to: 5; duration: 960; easing.type: Easing.InOutSine }
        NumberAnimation { to: 0; duration: 480; easing.type: Easing.InOutSine }
    }

    // Listening glow ring pulse
    SequentialAnimation on ringPulse {
        running: !Theme.reduceMotion && companion.visible && companion.state === "listening"
        loops: Animation.Infinite
        NumberAnimation { to: 1.24; duration: 700; easing.type: Easing.InOutSine }
        NumberAnimation { to: 0.94; duration: 700; easing.type: Easing.InOutSine }
    }

    // Speaking visor equalizer bars
    SequentialAnimation on speakBar0 {
        running: !Theme.reduceMotion && companion.visible && companion.state === "speaking"
        loops: Animation.Infinite
        NumberAnimation { to: 1.0; duration: 180; easing.type: Easing.InOutQuad }
        NumberAnimation { to: 0.25; duration: 210; easing.type: Easing.InOutQuad }
    }
    SequentialAnimation on speakBar1 {
        running: !Theme.reduceMotion && companion.visible && companion.state === "speaking"
        loops: Animation.Infinite
        NumberAnimation { to: 0.3; duration: 160; easing.type: Easing.InOutQuad }
        NumberAnimation { to: 1.0; duration: 200; easing.type: Easing.InOutQuad }
    }
    SequentialAnimation on speakBar2 {
        running: !Theme.reduceMotion && companion.visible && companion.state === "speaking"
        loops: Animation.Infinite
        NumberAnimation { to: 0.95; duration: 220; easing.type: Easing.InOutQuad }
        NumberAnimation { to: 0.35; duration: 190; easing.type: Easing.InOutQuad }
    }

    // Small state pill (Ready / Listening / Thinking / Speaking) tucked top-left of badge
    Rectangle {
        id: statePill
        visible: !companion.minimized
        anchors.right: heroBadge.left
        anchors.rightMargin: 6
        anchors.verticalCenter: heroBadge.verticalCenter
        height: 18
        width: stateRow.implicitWidth + 12
        radius: 9
        color: Theme.isDark ? Qt.rgba(0.06, 0.09, 0.22, 0.78) : Qt.rgba(1, 1, 1, 0.76)
        border.width: 1
        border.color: Theme.isDark ? Qt.rgba(stateAccent.r, stateAccent.g, stateAccent.b, 0.55) : Qt.rgba(1, 1, 1, 0.88)

        Row {
            id: stateRow
            anchors.centerIn: parent
            spacing: 4
            Rectangle {
                width: 5
                height: 5
                radius: 2.5
                color: companion.stateAccent
                anchors.verticalCenter: parent.verticalCenter
            }
            Text {
                text: companion.stateLabel
                color: Theme.textPrimary
                font.family: Theme.fontSans
                font.pixelSize: 9
                font.weight: Font.DemiBold
            }
        }
    }

    // "AERO / Your AI Assistant" glass badge above the robot
    Rectangle {
        id: heroBadge
        visible: !companion.minimized
        anchors.right: parent.right
        anchors.top: parent.top
        width: badgeCol.implicitWidth + 18
        height: badgeCol.implicitHeight + 10
        radius: 12
        color: Theme.isDark ? Qt.rgba(0.08, 0.11, 0.26, 0.78) : Qt.rgba(1, 1, 1, 0.74)
        border.width: 1
        border.color: Theme.glassBorder

        // Soft shadow behind badge
        Rectangle {
            z: -1
            anchors.fill: parent
            anchors.topMargin: 3
            anchors.bottomMargin: -3
            radius: parent.radius
            color: Theme.glassShadow
            opacity: Theme.isDark ? 0.55 : 0.75
        }

        Column {
            id: badgeCol
            anchors.centerIn: parent
            spacing: 0
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "AERO"
                color: Theme.textPrimary
                font.family: Theme.fontSans
                font.pixelSize: companion.compact ? 10 : 11
                font.weight: Font.Bold
                font.letterSpacing: 0.8
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Your AI Assistant"
                color: Theme.textSecondary
                font.family: Theme.fontSans
                font.pixelSize: companion.compact ? 8 : 9
                font.weight: Font.Medium
            }
        }
    }

    // Original QML Robot Mascot (clickable -> opens AssistantPage)
    Item {
        id: robotArea
        visible: !companion.minimized
        anchors.right: parent.right
        anchors.rightMargin: companion.compact ? 6 : 10
        anchors.bottom: parent.bottom
        width: 82 * companion.robotScale
        height: 92 * companion.robotScale
        scale: robotMouse.containsMouse && !Theme.reduceMotion ? 1.05 : 1.0
        Behavior on scale { NumberAnimation { duration: Theme.durationFast; easing.type: Theme.easingOut } }

        // Soft glowing ring under robot
        Rectangle {
            id: baseRing
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 2
            width: 68 * companion.robotScale
            height: 16 * companion.robotScale
            radius: height / 2
            color: Theme.isDark
                ? Qt.rgba(companion.stateAccent.r, companion.stateAccent.g, companion.stateAccent.b, 0.22)
                : Qt.rgba(0.16, 0.71, 0.96, 0.26)
            border.width: 1.5
            border.color: companion.stateAccent
            scale: companion.state === "listening" ? companion.ringPulse : 1.0
            opacity: companion.state === "listening" ? 0.95 : (Theme.isDark ? 0.65 : 0.78)
        }

        // Thinking rotating arc around the robot head
        Canvas {
            id: thinkingArc
            visible: companion.state === "thinking"
            width: 82 * companion.robotScale
            height: 82 * companion.robotScale
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: robotBodyWrap.verticalCenter
            anchors.verticalCenterOffset: -6 * companion.robotScale
            onVisibleChanged: if (visible) requestPaint()
            Connections {
                target: Theme
                function onIsDarkChanged() { thinkingArc.requestPaint() }
            }
            onPaint: {
                var ctx = getContext("2d")
                ctx.reset()
                ctx.strokeStyle = companion.stateAccent
                ctx.lineWidth = 2.4
                ctx.lineCap = "round"
                ctx.beginPath()
                ctx.arc(width / 2, height / 2, width * 0.44, -Math.PI * 0.4, Math.PI * 0.35)
                ctx.stroke()
            }
            RotationAnimation on rotation {
                running: thinkingArc.visible && !Theme.reduceMotion
                from: 0
                to: 360
                duration: 1300
                loops: Animation.Infinite
            }
        }

        // Floating Robot Body + Head
        Item {
            id: robotBodyWrap
            width: 64
            height: 76
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 10 * companion.robotScale
            scale: companion.robotScale
            transformOrigin: Item.Bottom
            transform: Translate { y: companion.floatY }

            // Antenna stem
            Rectangle {
                width: 3
                height: 11
                radius: 1.5
                color: "#7CC4FA"
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.top
                anchors.topMargin: 2
            }

            // Antenna glowing tip
            Rectangle {
                width: 8
                height: 8
                radius: 4
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.top
                color: companion.stateAccent
                border.width: 1.2
                border.color: "#FFFFFF"
            }

            // Left Ear Pod
            Rectangle {
                width: 8
                height: 16
                radius: 4
                x: 4
                y: 22
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "#7DD3FC" }
                    GradientStop { position: 1.0; color: "#38BDF8" }
                }
            }

            // Right Ear Pod
            Rectangle {
                width: 8
                height: 16
                radius: 4
                x: 52
                y: 22
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "#7DD3FC" }
                    GradientStop { position: 1.0; color: "#38BDF8" }
                }
            }

            // Left Arm
            Rectangle {
                width: 9
                height: 16
                radius: 4.5
                x: 9
                y: 50
                rotation: 16
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "#FFFFFF" }
                    GradientStop { position: 1.0; color: "#BAE6FD" }
                }
                border.width: 1
                border.color: "#93C5FD"
            }

            // Right Arm
            Rectangle {
                width: 9
                height: 16
                radius: 4.5
                x: 46
                y: 50
                rotation: -16
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "#FFFFFF" }
                    GradientStop { position: 1.0; color: "#BAE6FD" }
                }
                border.width: 1
                border.color: "#93C5FD"
            }

            // Rounded Torso
            Rectangle {
                width: 34
                height: 24
                radius: 12
                anchors.horizontalCenter: parent.horizontalCenter
                y: 48
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "#F8FBFF" }
                    GradientStop { position: 0.55; color: "#DCEEFF" }
                    GradientStop { position: 1.0; color: "#7CC4FA" }
                }
                border.width: 1
                border.color: "#FFFFFF"

                // Chest core light
                Rectangle {
                    width: 8
                    height: 8
                    radius: 4
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: 1
                    color: companion.stateAccent
                    opacity: 0.9
                }
            }

            // Rounded Head
            Rectangle {
                id: robotHead
                width: 48
                height: 36
                radius: 16
                anchors.horizontalCenter: parent.horizontalCenter
                y: 12
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "#FFFFFF" }
                    GradientStop { position: 0.65; color: "#E6F2FF" }
                    GradientStop { position: 1.0; color: "#B8DBFF" }
                }
                border.width: 1.2
                border.color: "#FFFFFF"

                // Subtle head specular sheen
                Rectangle {
                    width: 22
                    height: 4
                    radius: 2
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: 3
                    color: "#FFFFFF"
                    opacity: 0.85
                }

                // Dark Glossy Visor
                Rectangle {
                    id: visor
                    width: 38
                    height: 22
                    radius: 9
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: 2
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: "#0B1530" }
                        GradientStop { position: 1.0; color: "#1A2E5C" }
                    }
                    border.width: 1
                    border.color: "#4B86E8"

                    // Visor diagonal gloss reflection
                    Rectangle {
                        width: 16
                        height: 3
                        radius: 1.5
                        x: 5
                        y: 3
                        rotation: -12
                        color: "#FFFFFF"
                        opacity: 0.28
                    }

                    // Cyan Glowing Eyes (ready / listening / thinking)
                    Row {
                        id: eyeRow
                        visible: companion.state !== "speaking"
                        anchors.centerIn: parent
                        anchors.horizontalCenterOffset: companion.state === "thinking" ? companion.scanX : 0
                        spacing: 9

                        Rectangle {
                            width: 7
                            height: 9 * companion.eyeBlink
                            radius: 3.5
                            anchors.verticalCenter: parent.verticalCenter
                            color: companion.state === "listening" ? "#7DF9FF" : "#22D3EE"
                        }
                        Rectangle {
                            width: 7
                            height: 9 * companion.eyeBlink
                            radius: 3.5
                            anchors.verticalCenter: parent.verticalCenter
                            color: companion.state === "listening" ? "#7DF9FF" : "#22D3EE"
                        }
                    }

                    // Animated Equalizer Bars (speaking)
                    Row {
                        visible: companion.state === "speaking"
                        anchors.centerIn: parent
                        spacing: 4

                        Rectangle {
                            width: 4
                            height: Math.max(4, 13 * companion.speakBar0)
                            radius: 2
                            anchors.verticalCenter: parent.verticalCenter
                            color: "#22D3EE"
                        }
                        Rectangle {
                            width: 4
                            height: Math.max(4, 13 * companion.speakBar1)
                            radius: 2
                            anchors.verticalCenter: parent.verticalCenter
                            color: "#7DF9FF"
                        }
                        Rectangle {
                            width: 4
                            height: Math.max(4, 13 * companion.speakBar2)
                            radius: 2
                            anchors.verticalCenter: parent.verticalCenter
                            color: "#22D3EE"
                        }
                    }
                }
            }
        }

        MouseArea {
            id: robotMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: companion.openAssistant()
        }
    }

    // "Ask AERO" Pill Button (deep indigo-blue gradient #3340C8 -> #5B54E8)
    Item {
        id: askBtnWrap
        anchors.right: companion.minimized ? parent.right : robotArea.left
        anchors.rightMargin: companion.minimized ? 2 : (companion.compact ? 6 : 8)
        anchors.bottom: parent.bottom
        anchors.bottomMargin: companion.minimized ? 2 : (companion.compact ? 6 : 10)
        width: askRow.implicitWidth + (companion.minimized ? 24 : (companion.compact ? 22 : 28))
        height: companion.minimized ? 36 : (companion.compact ? 32 : 38)

        transform: Translate {
            y: (askMouse.containsMouse && !Theme.reduceMotion) ? -2 : 0
            Behavior on y { NumberAnimation { duration: Theme.durationFast; easing.type: Theme.easingOut } }
        }

        // Soft indigo shadow
        Rectangle {
            anchors.fill: parent
            anchors.topMargin: askMouse.containsMouse ? 7 : 5
            anchors.bottomMargin: askMouse.containsMouse ? -7 : -5
            radius: height / 2
            color: "#3340C8"
            opacity: Theme.isDark ? 0.35 : 0.28
        }

        Rectangle {
            id: askBtnBg
            anchors.fill: parent
            radius: height / 2
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.35)
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "#3340C8" }
                GradientStop { position: 1.0; color: "#5B54E8" }
            }

            Row {
                id: askRow
                anchors.centerIn: parent
                spacing: 7

                // White microphone icon
                Canvas {
                    width: 14
                    height: 15
                    anchors.verticalCenter: parent.verticalCenter
                    onPaint: {
                        var ctx = getContext("2d")
                        ctx.reset()
                        ctx.fillStyle = "#FFFFFF"
                        ctx.strokeStyle = "#FFFFFF"
                        ctx.lineWidth = 1.4
                        ctx.lineCap = "round"
                        ctx.beginPath()
                        ctx.roundedRect(4.5, 1.5, 5, 7.5, 2.5, 2.5)
                        ctx.fill()
                        ctx.beginPath()
                        ctx.arc(7, 7, 4.3, 0, Math.PI, false)
                        ctx.stroke()
                        ctx.beginPath()
                        ctx.moveTo(7, 11.3)
                        ctx.lineTo(7, 13.8)
                        ctx.moveTo(4.6, 13.8)
                        ctx.lineTo(9.4, 13.8)
                        ctx.stroke()
                    }
                }

                Text {
                    text: "Ask AERO"
                    color: "#FFFFFF"
                    font.family: Theme.fontSans
                    font.pixelSize: companion.compact ? 11 : 12
                    font.weight: Font.Bold
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
        }

        MouseArea {
            id: askMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: companion.openAssistant()
        }
    }
}
