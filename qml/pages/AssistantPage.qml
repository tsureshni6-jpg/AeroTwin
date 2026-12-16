import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import ".."
import "../components"

RowLayout {
    id: assistantPage
    spacing: 16

    property var extraMessages: []

    function sendPrompt(txt) {
        var trimmed = txt.trim()
        if (trimmed.length === 0) return

        var reply = ""
        if (trimmed.toLowerCase().indexOf("l2") !== -1) {
            reply = "Relative L2 error measures ||u - u*||₂ / ||u*||₂ across the entire domain. For "
                + (AppState.isCylinder ? "Cylinder Re = 100" : "Kovasznay Re = 40")
                + ", the current surrogate achieves " + AppState.relL2Value + ", well within the 2.0% validation tolerance."
        } else if (trimmed.toLowerCase().indexOf("reliable") !== -1) {
            reply = "Yes — all verification gates pass: RMSE is " + AppState.rmseValue
                + ", PDE residual is " + AppState.residualValue
                + ", and boundary discrepancy is " + AppState.boundaryValue
                + ". Predictions remain reliable inside the trained collocation bounds."
        } else {
            reply = "The active " + (AppState.isCylinder ? "Cylinder" : "Kovasznay")
                + " error plot highlights peak discrepancy near steep velocity gradients ("
                + (AppState.isCylinder ? "boundary layer r = 0.05 m" : "inlet channel x = -0.50")
                + "), while interior divergence stays below 1e-4."
        }

        var next = extraMessages.slice()
        next.push({ user: trimmed, assistant: reply })
        extraMessages = next
        promptField.text = ""
        AppState.assistantSpeaking = true
    }

    // LEFT: CHAT RESEARCH ASSISTANT CARD
    Rectangle {
        Layout.fillWidth: true
        Layout.preferredWidth: 67
        Layout.fillHeight: true
        radius: 12
        color: Theme.cardBg
        border.width: 1
        border.color: Theme.cardBorder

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
                                        ? "<span style='background-color:" + (Theme.isDark ? "#233558" : "#BFDBFE") + ";'>Around the cylinder wall (r = 0.05 m), the fluid velocity drops sharply to zero due to the no-slip boundary condition, creating a thin boundary layer with steep gradients.</span> Immediately behind the cylinder, alternating vortices shed into the wake—this rapid spatial variation is harder for a smooth neural network to resolve without denser collocation points near the surface."
                                        : "<span style='background-color:" + (Theme.isDark ? "#233558" : "#BFDBFE") + ";'>Near the channel inlet (x = -0.50), the exponential Kovasznay profile exhibits its steepest spatial curvature across y.</span> Downstream toward the outlet, velocity gradients decay exponentially at rate λ, allowing the tanh PINN to fit the smooth laminar profile within 0.38% relative L2 error."
                                }

                                // Embedded Linked Validation Plot Sub-card
                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 82
                                    radius: 10
                                    color: Theme.cardBg
                                    border.width: 1
                                    border.color: linkHover.containsMouse ? Theme.accentCyan : Theme.cardBorder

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
                                Layout.fillWidth: true
                                Layout.leftMargin: 38
                                implicitHeight: aTxt.implicitHeight + 24
                                radius: 12
                                color: Theme.cardBgInner
                                border.width: 1
                                border.color: Theme.cardBorder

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
                        }
                    }
                }
            }

            // Bottom Input Box
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 46
                radius: 23
                color: Theme.inputBg
                border.width: 1
                border.color: promptField.activeFocus ? Theme.accentPurple : Theme.inputBorder

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 6
                    spacing: 10

                    Text {
                        text: "🎙"
                        color: Theme.textSecondary
                        font.pixelSize: 14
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

            // Quick Suggestion Chips
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Repeater {
                    model: ["Explain this plot", "What does L2 error mean?", "Is the model reliable?"]
                    delegate: Rectangle {
                        height: 28
                        implicitWidth: chipTxt.implicitWidth + 22
                        radius: 14
                        color: chipMouse.containsMouse ? Theme.cardBgElevated : Theme.cardBgInner
                        border.width: 1
                        border.color: chipMouse.containsMouse ? Theme.accentPurple : Theme.cardBorder

                        Text {
                            id: chipTxt
                            anchors.centerIn: parent
                            text: modelData
                            color: Theme.textSecondary
                            font.family: Theme.fontSans
                            font.pixelSize: 12
                        }

                        MouseArea {
                            id: chipMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: assistantPage.sendPrompt(modelData)
                        }
                    }
                }

                Item { Layout.fillWidth: true }
            }
        }
    }

    // RIGHT: CONTEXT CARD
    StatCard {
        Layout.preferredWidth: 285
        Layout.minimumWidth: 245
        Layout.fillHeight: true
        title: "CONTEXT"
        tooltipText: "Live synchronized validation context attached to your assistant session."
        rightLabel: "LIVE SYNC"

        bodyContent: ColumnLayout {
            anchors.fill: parent
            spacing: 14

            // Active Plot Header + Thumbnail
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: "ACTIVE PLOT"
                        color: Theme.textMuted
                        font.family: Theme.fontSans
                        font.pixelSize: 10
                        font.weight: Font.Bold
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: AppState.isCylinder ? "Cylinder Re = 100" : "Kovasznay Re = 40"
                        color: Theme.accentCyan
                        font.family: Theme.fontMono
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                    }
                }

                FlowFieldCanvas {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 130
                    colormap: "error"
                    isCylinder: AppState.isCylinder
                    gridCols: 48
                    gridRows: 34
                }

                Text {
                    Layout.fillWidth: true
                    text: "Absolute Error |u - u*| (Warm Red-to-Gold)"
                    color: Theme.textMuted
                    font.family: Theme.fontSans
                    font.pixelSize: 11
                    horizontalAlignment: Text.AlignHCenter
                }
            }

            // Attached Metrics 2x2 Grid
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    text: "ATTACHED METRICS"
                    color: Theme.textMuted
                    font.family: Theme.fontSans
                    font.pixelSize: 10
                    font.weight: Font.Bold
                }

                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: 10
                    rowSpacing: 10

                    Repeater {
                        model: [
                            { label: "RMSE",     val: AppState.rmseValue },
                            { label: "REL L2",   val: AppState.relL2Value },
                            { label: "RESIDUAL", val: AppState.residualValue },
                            { label: "BOUNDARY", val: AppState.boundaryValue }
                        ]
                        delegate: Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 62
                            radius: 9
                            color: Theme.cardBgInner
                            border.width: 1
                            border.color: Theme.cardBorder

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 4
                                Text {
                                    text: modelData.label
                                    color: Theme.textMuted
                                    font.family: Theme.fontSans
                                    font.pixelSize: 10
                                    font.weight: Font.Bold
                                }
                                Text {
                                    text: modelData.val
                                    color: Theme.textPrimary
                                    font.family: Theme.fontMono
                                    font.pixelSize: 13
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
