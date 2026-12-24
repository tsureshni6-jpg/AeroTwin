import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import ".."
import "../components"

GridLayout {
    id: assistantPage
    columns: width < 820 ? 1 : 2
    columnSpacing: 16
    rowSpacing: 16

    readonly property bool hasEngine: (typeof assistantEngine !== "undefined" && assistantEngine !== null)
    readonly property bool hasVoice: (typeof voiceBridge !== "undefined" && voiceBridge !== null)
    readonly property bool hasAero: (typeof voiceAssistant !== "undefined" && voiceAssistant !== null)
    property var extraMessages: []
    property bool isTyping: false
    property string _pendingReply: ""
    property string voiceMessage: ""
    property bool voiceMessageIsError: false
    property string aeroState: hasAero ? voiceAssistant.state : "OFF"
    property string aeroHeard: ""
    property string aeroAnswer: ""

    function scrollToBottom() {
        var flick = chatScroll.contentItem
        if (flick && flick.contentHeight > flick.height) {
            flick.contentY = flick.contentHeight - flick.height
        }
    }

    function sendPrompt(txt) {
        var trimmed = txt.trim()
        if (trimmed.length === 0) return

        voiceMessage = ""
        var next = extraMessages.slice()
        next.push({ user: trimmed, assistant: "" })
        extraMessages = next
        promptField.text = ""
        isTyping = true
        AppState.assistantSpeaking = false
        scrollTimer.restart()

        if (hasEngine) {
            assistantEngine.ask(trimmed)
        } else {
            _pendingReply = "The assistant backend isn't connected yet. Launch AeroTwin with main_login.py to query live telemetry and the knowledge base."
            typingTimer.restart()
        }
    }

    Connections {
        target: assistantPage.hasEngine ? assistantEngine : null
        function onAnswerReady(text) {
            assistantPage._pendingReply = text
            typingTimer.restart()
        }
    }

    Connections {
        target: assistantPage.hasAero ? voiceAssistant : null
        function onStateChanged(st) {
            assistantPage.aeroState = st
            AppState.assistantSpeaking = (st === "SPEAKING" || st === "GREETING")
        }
        function onHeardText(txt) {
            assistantPage.aeroHeard = txt
            assistantPage.voiceMessage = ""
            var next = assistantPage.extraMessages.slice()
            next.push({ user: txt, assistant: "" })
            assistantPage.extraMessages = next
            assistantPage.isTyping = true
            scrollTimer.restart()
        }
        function onAnswerText(txt) {
            assistantPage.aeroAnswer = txt
            var next = assistantPage.extraMessages.slice()
            if (next.length > 0 && next[next.length - 1].assistant === "") {
                next[next.length - 1] = { user: next[next.length - 1].user, assistant: txt }
            } else {
                next.push({ user: "Hey Aero", assistant: txt })
            }
            assistantPage.extraMessages = next
            assistantPage.isTyping = false
            scrollTimer.restart()
        }
        function onErrorMessage(msg) {
            assistantPage.voiceMessageIsError = true
            assistantPage.voiceMessage = msg
            voiceMsgTimer.restart()
        }
    }

    Connections {
        target: assistantPage.hasVoice ? voiceBridge : null
        function onSpeakingChanged(isSpeaking) {
            AppState.assistantSpeaking = isSpeaking
        }
        function onTranscriptReady(text) {
            promptField.text = text
            assistantPage.sendPrompt(text)
        }
        function onVoiceError(message) {
            assistantPage.voiceMessageIsError = true
            assistantPage.voiceMessage = message
            voiceMsgTimer.restart()
        }
        function onStatusChanged(text) {
            if (text && text.length > 0) {
                assistantPage.voiceMessageIsError = false
                assistantPage.voiceMessage = text
            } else if (!assistantPage.voiceMessageIsError) {
                assistantPage.voiceMessage = ""
            }
        }
    }

    Timer {
        id: voiceMsgTimer
        interval: 6000
        repeat: false
        onTriggered: {
            if (assistantPage.voiceMessageIsError)
                assistantPage.voiceMessage = ""
        }
    }

    Timer {
        id: typingTimer
        interval: Theme.reduceMotion ? 50 : 380
        repeat: false
        onTriggered: {
            var reply = assistantPage._pendingReply
            var next = assistantPage.extraMessages.slice()
            if (next.length > 0) {
                next[next.length - 1] = {
                    user: next[next.length - 1].user,
                    assistant: reply
                }
                assistantPage.extraMessages = next
            }
            assistantPage.isTyping = false
            assistantPage._pendingReply = ""
            scrollTimer.restart()
            if (AppState.voiceOn && assistantPage.hasVoice && reply.length > 0) {
                voiceBridge.speak(reply, AppState.voiceSpeed, AppState.voiceGender)
            }
        }
    }

    Timer {
        id: scrollTimer
        interval: 40
        repeat: false
        onTriggered: assistantPage.scrollToBottom()
    }

    // LEFT: CHAT RESEARCH ASSISTANT CARD
    Item {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        Layout.preferredWidth: assistantPage.columns === 1 ? -1 : 67
        Layout.fillHeight: true
        Layout.minimumHeight: 280

        GlassPanel {
            anchors.fill: parent
            radius: 20
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 12

            // Assistant Card Header
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    text: "✦  AEROTWIN RESEARCH ASSISTANT"
                    color: Theme.accentCyan
                    font.family: Theme.fontSans
                    font.pixelSize: 11
                    font.weight: Font.Bold
                    font.letterSpacing: 0.7
                }

                Item { Layout.fillWidth: true }

                Rectangle {
                    height: 24
                    implicitWidth: speakRow.implicitWidth + 18
                    radius: 12
                    color: Theme.cardBgInner
                    border.width: 1
                    border.color: AppState.assistantSpeaking ? Theme.accentPurple : Theme.cardBorder

                    Row {
                        id: speakRow
                        anchors.centerIn: parent
                        spacing: 6

                        Rectangle {
                            width: 8
                            height: 8
                            radius: 4
                            color: AppState.assistantSpeaking ? Theme.accentCyanBright : Theme.textMuted
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Text {
                            text: AppState.assistantSpeaking ? "SPEAKING..." : "PAUSED"
                            color: AppState.assistantSpeaking ? Theme.textPrimary : Theme.textMuted
                            font.family: Theme.fontMono
                            font.pixelSize: 10
                            font.weight: Font.Bold
                        }
                    }
                }
            }

            // Scrollable Conversation Feed
            ScrollView {
                id: chatScroll
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: availableWidth
                clip: true

                ColumnLayout {
                    width: chatScroll.availableWidth
                    spacing: 14

                    // Starter User Bubble
                    RowLayout {
                        Layout.fillWidth: true
                        Item { Layout.fillWidth: true }

                        Rectangle {
                            implicitWidth: Math.min(chatScroll.availableWidth * 0.75, starterUserTxt.implicitWidth + 28)
                            implicitHeight: starterUserTxt.implicitHeight + 18
                            radius: 16
                            color: Theme.accentPurple

                            Text {
                                id: starterUserTxt
                                anchors.centerIn: parent
                                width: parent.width - 28
                                text: AppState.isCylinder
                                    ? "Why is the error high near the cylinder?"
                                    : "Why is the error highest near the channel inlet?"
                                color: "#FFFFFF"
                                font.family: Theme.fontSans
                                font.pixelSize: 13
                                font.weight: Font.Medium
                                wrapMode: Text.WordWrap
                            }
                        }
                    }

                    // Starter Rich Assistant Response
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignTop
                        spacing: 10

                        // Sparkle Avatar
                        Rectangle {
                            Layout.preferredWidth: 28
                            Layout.preferredHeight: 28
                            Layout.alignment: Qt.AlignTop
                            radius: 14
                            color: Theme.cardBgElevated
                            border.width: 1
                            border.color: Theme.cardBorderHover

                            Text {
                                anchors.centerIn: parent
                                text: "✦"
                                color: Theme.accentCyan
                                font.pixelSize: 13
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: respCol.implicitHeight + 28
                            radius: 12
                            color: Theme.cardBgInner
                            border.width: 1
                            border.color: Theme.cardBorder

                            ColumnLayout {
                                id: respCol
                                anchors.fill: parent
                                anchors.margins: 14
                                spacing: 12

                                // Audio playback bar
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Rectangle {
                                        implicitWidth: pauseRow.implicitWidth + 16
                                        height: 24
                                        radius: 12
                                        color: Theme.cardBgElevated
                                        border.width: 1
                                        border.color: Theme.cardBorderHover

                                        Row {
                                            id: pauseRow
                                            anchors.centerIn: parent
                                            spacing: 5
                                            Text {
                                                text: AppState.assistantSpeaking ? "⏸" : "▶"
                                                color: Theme.accentCyan
                                                font.pixelSize: 10
                                            }
                                            Text {
                                                text: AppState.assistantSpeaking ? "PAUSE" : "RESUME"
                                                color: Theme.accentCyan
                                                font.family: Theme.fontSans
                                                font.pixelSize: 10
                                                font.weight: Font.Bold
                                            }
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: AppState.assistantSpeaking = !AppState.assistantSpeaking
                                        }
                                    }

                                    Text {
                                        text: "↻"
                                        color: Theme.textSecondary
                                        font.pixelSize: 13
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: AppState.assistantSpeaking = true
                                        }
                                    }

                                    Item { Layout.fillWidth: true }

                                    Text {
                                        text: AppState.assistantSpeaking ? "||| SPEAKING..." : "IDLE"
                                        color: Theme.accentCyan
                                        font.family: Theme.fontMono
                                        font.pixelSize: 10
                                        font.weight: Font.Bold
                                    }
                                }

                                // Highlighted Answer Body
                                Text {
                                    Layout.fillWidth: true
                                    textFormat: Text.RichText
                                    wrapMode: Text.WordWrap
                                    lineHeight: 1.45
                                    color: Theme.textPrimary
                                    font.family: Theme.fontSans
                                    font.pixelSize: 13
                                    text: AppState.isCylinder
                                        ? "<span style='background-color:" + (Theme.isDark ? Theme.highlightChipBgDark : Theme.highlightChipBgLight) + ";'>Around the cylinder wall (r = 0.05 m), the fluid velocity drops sharply to zero due to the no-slip boundary condition, creating a thin boundary layer with steep gradients.</span> Immediately behind the cylinder, alternating vortices shed into the wake—this rapid spatial variation is harder for a smooth neural network to resolve without denser collocation points near the surface."
                                        : "<span style='background-color:" + (Theme.isDark ? Theme.highlightChipBgDark : Theme.highlightChipBgLight) + ";'>Near the channel inlet (x = -0.50), the exponential Kovasznay profile exhibits its steepest spatial curvature across y.</span> Downstream toward the outlet, velocity gradients decay exponentially at rate λ, allowing the tanh PINN to fit the smooth laminar profile within 0.38% relative L2 error."
                                }

                                // Embedded Linked Validation Plot Sub-card
                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 82
                                    radius: 10
                                    color: Theme.glassFillInner
                                    border.width: 1
                                    border.color: linkHover.containsMouse ? Theme.accentCyan : Theme.glassBorder

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.margins: 10
                                        spacing: 12

                                        FlowFieldCanvas {
                                            Layout.preferredWidth: 96
                                            Layout.fillHeight: true
                                            colormap: "error"
                                            isCylinder: AppState.isCylinder
                                            gridCols: 36
                                            gridRows: 24
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 3

                                            Text {
                                                text: "LINKED VALIDATION PLOT"
                                                color: Theme.textMuted
                                                font.family: Theme.fontSans
                                                font.pixelSize: 10
                                                font.weight: Font.Bold
                                                font.letterSpacing: 0.6
                                            }
                                            Text {
                                                Layout.fillWidth: true
                                                text: AppState.isCylinder
                                                    ? "Cylinder Absolute Error (|u - u*|) · Peak near boundary layer"
                                                    : "Kovasznay Absolute Error (|u - u*|) · Peak near inlet"
                                                color: Theme.textPrimary
                                                font.family: Theme.fontSans
                                                font.pixelSize: 12
                                                font.weight: Font.Medium
                                                elide: Text.ElideRight
                                            }
                                            Text {
                                                text: (AppState.isCylinder ? "Max |Err| = 1.8e-02" : "Max |Err| = 6.7e-03")
                                                      + "  → Open in Validation"
                                                color: Theme.accentAmber
                                                font.family: Theme.fontMono
                                                font.pixelSize: 11
                                                font.weight: Font.DemiBold
                                            }
                                        }
                                    }

                                    MouseArea {
                                        id: linkHover
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: AppState.currentPage = 2
                                    }
                                }
                            }
                        }
                    }

                    // Additional User / Assistant Exchanges
                    Repeater {
                        model: assistantPage.extraMessages
                        delegate: ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 10

                            RowLayout {
                                Layout.fillWidth: true
                                Item { Layout.fillWidth: true }
                                Rectangle {
                                    implicitWidth: Math.min(chatScroll.availableWidth * 0.75, uTxt.implicitWidth + 28)
                                    implicitHeight: uTxt.implicitHeight + 18
                                    radius: 16
                                    color: Theme.accentPurple
                                    Text {
                                        id: uTxt
                                        anchors.centerIn: parent
                                        width: parent.width - 28
                                        text: modelData.user
                                        color: "#FFFFFF"
                                        font.family: Theme.fontSans
                                        font.pixelSize: 13
                                        wrapMode: Text.WordWrap
                                    }
                                }
                            }

                            Rectangle {
                                visible: modelData.assistant.length > 0
                                Layout.fillWidth: true
                                Layout.leftMargin: 38
                                implicitHeight: aTxt.implicitHeight + 24
                                radius: 12
                                color: Theme.glassFillInner
                                border.width: 1
                                border.color: Theme.glassBorder

                                Text {
                                    id: aTxt
                                    anchors.fill: parent
                                    anchors.margins: 12
                                    text: modelData.assistant
                                    color: Theme.textPrimary
                                    font.family: Theme.fontSans
                                    font.pixelSize: 13
                                    lineHeight: 1.4
                                    wrapMode: Text.WordWrap
                                }
                            }

                            // Animated typing indicator while waiting for assistantEngine
                            Rectangle {
                                visible: modelData.assistant.length === 0 && assistantPage.isTyping && index === assistantPage.extraMessages.length - 1
                                Layout.leftMargin: 38
                                implicitWidth: typingRow.implicitWidth + 24
                                implicitHeight: 34
                                radius: 12
                                color: Theme.glassFillInner
                                border.width: 1
                                border.color: Theme.glassBorder

                                Row {
                                    id: typingRow
                                    anchors.centerIn: parent
                                    spacing: 6

                                    Repeater {
                                        model: 3
                                        delegate: Rectangle {
                                            required property int index
                                            width: 7
                                            height: 7
                                            radius: 3.5
                                            color: Theme.accentPrimary
                                            opacity: Theme.reduceMotion ? 0.85 : 0.35

                                            SequentialAnimation on opacity {
                                                running: assistantPage.isTyping && !Theme.reduceMotion
                                                loops: Animation.Infinite
                                                PauseAnimation { duration: index * 140 }
                                                NumberAnimation { to: 1.0; duration: 280; easing.type: Easing.InOutSine }
                                                NumberAnimation { to: 0.3; duration: 280; easing.type: Easing.InOutSine }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Friendly voice status / error banner (no microphone, missing model, listening, etc.)
            Rectangle {
                visible: assistantPage.voiceMessage.length > 0
                Layout.fillWidth: true
                implicitHeight: voiceBannerTxt.implicitHeight + 14
                radius: 10
                color: assistantPage.voiceMessageIsError ? Theme.statusWarningBg : Theme.statusNormalBg
                border.width: 1
                border.color: assistantPage.voiceMessageIsError ? Theme.statusWarningBorder : Theme.statusNormalBorder

                Text {
                    id: voiceBannerTxt
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    verticalAlignment: Text.AlignVCenter
                    text: assistantPage.voiceMessage
                    color: assistantPage.voiceMessageIsError ? Theme.statusWarning : Theme.statusNormal
                    font.family: Theme.fontSans
                    font.pixelSize: 12
                    wrapMode: Text.WordWrap
                }
            }

            // Bottom Input Box
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 46
                radius: 23
                color: Theme.inputBg
                border.width: 1
                border.color: (assistantPage.hasVoice && voiceBridge.listening)
                    ? Theme.statusCritical
                    : (promptField.activeFocus ? Theme.accentPrimary : Theme.inputBorder)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 6
                    anchors.rightMargin: 6
                    spacing: 10

                    // Microphone Button with animated pulsing ring while listening
                    Item {
                        id: micWrap
                        Layout.preferredWidth: 34
                        Layout.preferredHeight: 34
                        readonly property bool isListening: assistantPage.hasVoice && voiceBridge.listening

                        // Animated pulsing ring while listening (respects Theme.reduceMotion)
                        Rectangle {
                            id: micPulseRing
                            anchors.centerIn: parent
                            width: 34
                            height: 34
                            radius: 17
                            color: "transparent"
                            border.width: 2
                            border.color: Theme.statusCritical
                            visible: micWrap.isListening
                            scale: Theme.reduceMotion ? 1.15 : 1.0
                            opacity: Theme.reduceMotion ? 0.85 : 0.9

                            ParallelAnimation {
                                running: micWrap.isListening && !Theme.reduceMotion
                                loops: Animation.Infinite
                                NumberAnimation { target: micPulseRing; property: "scale"; from: 1.0; to: 1.5; duration: 900; easing.type: Easing.OutCubic }
                                NumberAnimation { target: micPulseRing; property: "opacity"; from: 0.9; to: 0.0; duration: 900; easing.type: Easing.OutCubic }
                            }
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: 17
                            color: micWrap.isListening
                                ? Theme.statusCritical
                                : (micMouse.containsMouse ? Theme.glassFillElevated : Theme.glassFillInner)
                            border.width: 1
                            border.color: micWrap.isListening
                                ? Theme.statusCritical
                                : (micMouse.containsMouse ? Theme.accentPrimary : Theme.glassBorder)
                            scale: (micMouse.pressed && !Theme.reduceMotion) ? 0.92 : 1.0
                            Behavior on scale { NumberAnimation { duration: Theme.durationFast; easing.type: Theme.easingOut } }
                            Behavior on color { ColorAnimation { duration: Theme.durationFast } }

                            Canvas {
                                anchors.centerIn: parent
                                width: 16
                                height: 16
                                property bool lit: micWrap.isListening
                                property bool dark: Theme.isDark
                                onLitChanged: requestPaint()
                                onDarkChanged: requestPaint()
                                Component.onCompleted: requestPaint()
                                onPaint: {
                                    var ctx = getContext("2d")
                                    ctx.reset()
                                    var col = lit ? "#FFFFFF" : Theme.textSecondary
                                    ctx.strokeStyle = col
                                    ctx.fillStyle = col
                                    ctx.lineWidth = 1.5
                                    ctx.lineCap = "round"
                                    // Mic capsule
                                    ctx.beginPath()
                                    ctx.roundedRect(5.8, 2, 4.4, 7.6, 2.2, 2.2)
                                    ctx.stroke()
                                    // Cradle arc
                                    ctx.beginPath()
                                    ctx.arc(8, 7.6, 4.3, 0, Math.PI, false)
                                    ctx.stroke()
                                    // Stand
                                    ctx.beginPath()
                                    ctx.moveTo(8, 11.9)
                                    ctx.lineTo(8, 14.2)
                                    ctx.moveTo(5.6, 14.2)
                                    ctx.lineTo(10.4, 14.2)
                                    ctx.stroke()
                                }
                            }

                            MouseArea {
                                id: micMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (assistantPage.hasVoice) {
                                        voiceBridge.toggleListening()
                                    } else {
                                        assistantPage.voiceMessageIsError = true
                                        assistantPage.voiceMessage = "Voice backend unavailable. Launch AeroTwin with main_login.py."
                                        voiceMsgTimer.restart()
                                    }
                                }
                            }

                            ToolTip.visible: micMouse.containsMouse
                            ToolTip.delay: 250
                            ToolTip.text: parent.isListening ? "Stop listening" : "Speak a question (offline Vosk)"
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 46

                        TextInput {
                            id: promptField
                            anchors.fill: parent
                            verticalAlignment: TextInput.AlignVCenter
                            color: Theme.textPrimary
                            font.family: Theme.fontSans
                            font.pixelSize: 13
                            clip: true
                            selectByMouse: true
                            onAccepted: assistantPage.sendPrompt(text)

                            Text {
                                anchors.fill: parent
                                verticalAlignment: Text.AlignVCenter
                                text: "Ask about residuals, boundary errors, or physical reliability..."
                                color: Theme.textMuted
                                font.family: Theme.fontSans
                                font.pixelSize: 13
                                elide: Text.ElideRight
                                visible: promptField.text.length === 0 && !promptField.activeFocus
                            }
                        }
                    }

                    Rectangle {
                        width: 34
                        height: 34
                        radius: 17
                        color: sendMouse.containsMouse ? Theme.accentPurpleHover : Theme.accentPurple

                        Text {
                            anchors.centerIn: parent
                            text: "➤"
                            color: "#FFFFFF"
                            font.pixelSize: 13
                        }

                        MouseArea {
                            id: sendMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: assistantPage.sendPrompt(promptField.text)
                        }
                    }
                }
            }

            // Quick Suggestion Chips (wraps cleanly at any window width)
            Flow {
                Layout.fillWidth: true
                spacing: 8

                Repeater {
                    model: [
                        "Hottest blade?",
                        "Coolest blade?",
                        "Any alerts?",
                        "System status?",
                        "What is Prediction?",
                        "What is a PINN?"
                    ]
                    delegate: Rectangle {
                        id: chipItem
                        required property string modelData
                        height: 28
                        width: chipTxt.implicitWidth + 22
                        radius: 14
                        color: chipMouse.containsMouse ? Theme.glassFillElevated : Theme.glassFillInner
                        border.width: 1
                        border.color: chipMouse.containsMouse ? Theme.accentPrimary : Theme.glassBorder
                        scale: (chipMouse.pressed && !Theme.reduceMotion) ? 0.95 : 1.0
                        Behavior on scale { NumberAnimation { duration: Theme.durationFast; easing.type: Theme.easingOut } }

                        Text {
                            id: chipTxt
                            anchors.centerIn: parent
                            text: chipItem.modelData
                            color: Theme.textSecondary
                            font.family: Theme.fontSans
                            font.pixelSize: 12
                        }

                        MouseArea {
                            id: chipMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: assistantPage.sendPrompt(chipItem.modelData)
                        }
                    }
                }
            }
        }
    }

    // RIGHT: AERO VOICE ORB + CONTROLS + CONTEXT
    StatCard {
        Layout.fillWidth: assistantPage.columns === 1
        Layout.preferredWidth: assistantPage.columns === 1 ? -1 : 285
        Layout.minimumWidth: assistantPage.columns === 1 ? 0 : 210
        Layout.fillHeight: assistantPage.columns === 2
        Layout.preferredHeight: assistantPage.columns === 1 ? 240 : -1
        title: "AERO VOICE & CONTEXT"
        tooltipText: "Hands-free Aero voice orb, wake-word controls, and synchronized validation context."
        rightLabel: assistantPage.aeroState === "OFF" ? "IDLE" : "ACTIVE"

        bodyContent: ColumnLayout {
            anchors.fill: parent
            spacing: 10

            // Voice Orb Card
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: orbCol.implicitHeight + 20
                radius: 14
                color: Theme.glassFillInner
                border.width: 1
                border.color: Theme.glassBorder

                ColumnLayout {
                    id: orbCol
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 6

                    VoiceOrb {
                        Layout.alignment: Qt.AlignHCenter
                        assistantState: assistantPage.aeroState
                        orbSize: 82
                        onClicked: {
                            if (!assistantPage.hasAero) return
                            if (assistantPage.aeroState === "SPEAKING" || assistantPage.aeroState === "GREETING") {
                                voiceAssistant.stop()
                            } else if (assistantPage.aeroState === "OFF") {
                                voiceAssistant.syncVoicePrefs(AppState.voiceOn, AppState.voiceSpeed, AppState.voiceGender)
                                voiceAssistant.start()
                            } else {
                                voiceAssistant.stop()
                            }
                        }
                    }

                    // Live transcript of what user said
                    Text {
                        visible: assistantPage.aeroHeard.length > 0
                        Layout.fillWidth: true
                        text: "You: \"" + assistantPage.aeroHeard + "\""
                        color: Theme.textPrimary
                        font.family: Theme.fontSans
                        font.pixelSize: 11
                        wrapMode: Text.WordWrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                        horizontalAlignment: Text.AlignHCenter
                    }

                    // Latest spoken answer preview
                    Text {
                        visible: assistantPage.aeroAnswer.length > 0
                        Layout.fillWidth: true
                        text: assistantPage.aeroAnswer
                        color: Theme.textSecondary
                        font.family: Theme.fontSans
                        font.pixelSize: 11
                        wrapMode: Text.WordWrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                        horizontalAlignment: Text.AlignHCenter
                    }

                    // Compact voice controls row (Wake / Mute / Mic / STOP)
                    GridLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: 2
                        columns: 2
                        columnSpacing: 6
                        rowSpacing: 6

                        component MiniToggle: Rectangle {
                            property string lbl: ""
                            property bool isOn: false
                            property color activeCol: Theme.accentPrimary
                            signal toggled()
                            Layout.fillWidth: true
                            Layout.preferredHeight: 26
                            radius: 8
                            color: isOn ? Qt.rgba(activeCol.r, activeCol.g, activeCol.b, 0.22) : Theme.glassFillInner
                            border.width: 1
                            border.color: isOn ? activeCol : Theme.glassBorder
                            Text {
                                anchors.centerIn: parent
                                text: parent.lbl
                                color: parent.isOn ? parent.activeCol : Theme.textSecondary
                                font.family: Theme.fontSans
                                font.pixelSize: 10
                                font.weight: Font.DemiBold
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: parent.toggled()
                            }
                        }

                        MiniToggle {
                            lbl: "Wake: " + ((assistantPage.hasAero && voiceAssistant.wakeWordEnabled) ? "ON" : "OFF")
                            isOn: assistantPage.hasAero && voiceAssistant.wakeWordEnabled
                            activeCol: Theme.accentSecondary
                            onToggled: if (assistantPage.hasAero) voiceAssistant.setWakeWordEnabled(!voiceAssistant.wakeWordEnabled)
                        }
                        MiniToggle {
                            lbl: "Mute: " + ((assistantPage.hasAero && voiceAssistant.muteReplies) ? "ON" : "OFF")
                            isOn: assistantPage.hasAero && voiceAssistant.muteReplies
                            activeCol: Theme.statusWarning
                            onToggled: if (assistantPage.hasAero) voiceAssistant.setMuteReplies(!voiceAssistant.muteReplies)
                        }
                        MiniToggle {
                            lbl: "Mic: " + ((assistantPage.hasAero && voiceAssistant.micEnabled) ? "ON" : "OFF")
                            isOn: assistantPage.hasAero && voiceAssistant.micEnabled
                            activeCol: Theme.statusNormal
                            onToggled: if (assistantPage.hasAero) voiceAssistant.setMicEnabled(!voiceAssistant.micEnabled)
                        }
                        MiniToggle {
                            lbl: "■ STOP"
                            isOn: assistantPage.aeroState === "SPEAKING" || assistantPage.aeroState === "GREETING"
                            activeCol: Theme.statusCritical
                            onToggled: {
                                if (assistantPage.hasAero) voiceAssistant.stop()
                                if (assistantPage.hasVoice) voiceBridge.stop()
                                AppState.assistantSpeaking = false
                            }
                        }
                    }
                }
            }

            // Active Plot Header + Thumbnail
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: "ACTIVE PLOT"
                        color: Theme.textMuted
                        font.family: Theme.fontSans
                        font.pixelSize: Theme.typeLabel
                        font.weight: Theme.weightLabel
                        font.letterSpacing: Theme.spacingLabel
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: AppState.isCylinder ? "Cylinder Re=100" : "Kovasznay Re=40"
                        color: Theme.accentCyan
                        font.family: Theme.fontMono
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                    }
                }

                FlowFieldCanvas {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 82
                    colormap: "error"
                    isCylinder: AppState.isCylinder
                    gridCols: 48
                    gridRows: 34
                }
            }

            // Attached Metrics 2x2 Grid
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 6

                Text {
                    text: "ATTACHED METRICS"
                    color: Theme.textMuted
                    font.family: Theme.fontSans
                    font.pixelSize: Theme.typeLabel
                    font.weight: Theme.weightLabel
                    font.letterSpacing: Theme.spacingLabel
                }

                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: 8
                    rowSpacing: 8

                    Repeater {
                        model: [
                            { label: "RMSE",     val: AppState.rmseValue },
                            { label: "REL L2",   val: AppState.relL2Value },
                            { label: "RESIDUAL", val: AppState.residualValue },
                            { label: "BOUNDARY", val: AppState.boundaryValue }
                        ]
                        delegate: Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 48
                            radius: 9
                            color: Theme.glassFillInner
                            border.width: 1
                            border.color: Theme.glassBorder

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 8
                                spacing: 2
                                Text {
                                    text: modelData.label
                                    color: Theme.textMuted
                                    font.family: Theme.fontSans
                                    font.pixelSize: 9
                                    font.weight: Font.Bold
                                }
                                Text {
                                    text: modelData.val
                                    color: Theme.textPrimary
                                    font.family: Theme.fontMono
                                    font.pixelSize: 12
                                    font.weight: Font.Bold
                                }
                            }
                        }
                    }
                }
            }

            Item { Layout.fillHeight: true }

            // Checkpoint Footer
            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "Checkpoint"
                    color: Theme.textMuted
                    font.family: Theme.fontSans
                    font.pixelSize: 11
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: AppState.checkpointText
                    color: Theme.textPrimary
                    font.family: Theme.fontMono
                    font.pixelSize: 11
                    font.weight: Font.Bold
                }
            }
        }
    }
}
