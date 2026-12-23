import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import ".."
import "../components"

Item {
    id: page

    // ---------- data ----------
    // limits come from bridge/limits.py (config.json); fall back to 75 / 90
    property real warnLimit: (typeof limits !== "undefined" && limits) ? limits.warning : 75
    property real critLimit: (typeof limits !== "undefined" && limits) ? limits.critical : 90
    property bool bridgeReady: typeof predictionBridge !== "undefined"

    property var history: []
    property bool running: false
    property bool hasResult: false
    property real predicted: 0
    property real shownPredicted: predicted
    Behavior on shownPredicted { NumberAnimation { duration: Theme.durationSlow; easing.type: Theme.easingOut } }
    property string unit: "C"
    property bool isDemo: true
    property string errorText: ""

    readonly property color dangerColor: Theme.statusCritical
    readonly property bool canPredict: bridgeReady && !running
    readonly property color statusColor: !hasResult ? Theme.textMuted
                                       : predicted >= critLimit ? Theme.statusCritical
                                       : predicted >= warnLimit ? Theme.statusWarning
                                       : Theme.statusNormal
    readonly property string statusText: !hasResult ? "Press Predict"
                                       : predicted >= critLimit ? "DANGER"
                                       : predicted >= warnLimit ? "HIGH"
                                       : "NORMAL"

    function runPredict() {
        page.running = true
        page.errorText = ""
        predictionBridge.runPrediction(xS.value, yS.value, tS.value)
    }

    Connections {
        target: page.bridgeReady ? predictionBridge : null

        function onPredictionReady(result) {
            page.running = false
            page.errorText = ""
            page.predicted = result.predicted
            page.unit = result.unit
            page.isDemo = result.is_demo
            page.hasResult = true
            var h = page.history.slice()
            h.push(result.predicted)
            if (h.length > 20) h.shift()
            page.history = h
            if (Theme.reduceMotion) {
                chart.drawProgress = 1.0
                chart.requestPaint()
            } else {
                chartDrawAnim.restart()
            }
        }

        function onPredictionFailed(message) {
            page.running = false
            page.errorText = "Prediction could not be completed. Please try again.\n" + message
        }
    }

    // ---------- small reusable pieces ----------
    component LabeledSlider: ColumnLayout {
        id: ls
        property string title: ""
        property string valueText: ""
        property alias from: sl.from
        property alias to: sl.to
        property alias stepSize: sl.stepSize
        property alias value: sl.value
        Layout.fillWidth: true
        spacing: 4

        RowLayout {
            Layout.fillWidth: true
            Text {
                text: ls.title
                color: Theme.textSecondary
                font.family: Theme.fontSans
                font.pixelSize: 12
            }
            Item { Layout.fillWidth: true }
            Text {
                text: ls.valueText
                color: Theme.accentCyan
                font.family: Theme.fontMono
                font.pixelSize: 12
                font.weight: Font.Bold
            }
        }

        Slider {
            id: sl
            Layout.fillWidth: true

            background: Rectangle {
                x: sl.leftPadding
                y: sl.topPadding + sl.availableHeight / 2 - height / 2
                width: sl.availableWidth
                height: 4
                radius: 2
                color: Theme.cardBorder

                Rectangle {
                    width: sl.visualPosition * parent.width
                    height: parent.height
                    radius: 2
                    color: Theme.accentPurple
                }
            }

            handle: Rectangle {
                x: sl.leftPadding + sl.visualPosition * (sl.availableWidth - width)
                y: sl.topPadding + sl.availableHeight / 2 - height / 2
                width: 14
                height: 14
                radius: 7
                color: "#FFFFFF"
                border.color: Theme.accentPurple
                border.width: 2
            }
        }
    }

    // ---------- layout ----------
    RowLayout {
        anchors.fill: parent
        spacing: 18

        // LEFT: inputs
        Item {
            Layout.preferredWidth: 300
            Layout.fillHeight: true

            GlassPanel {
                anchors.fill: parent
                radius: 20
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 12

                Text {
                    text: "INPUTS"
                    color: Theme.textMuted
                    font.family: Theme.fontSans
                    font.pixelSize: Theme.typeLabel
                    font.weight: Theme.weightLabel
                    font.letterSpacing: Theme.spacingLabel
                }

                LabeledSlider {
                    id: xS
                    title: "x position"
                    from: 0; to: 1; stepSize: 0.01; value: 0.5
                    valueText: xS.value.toFixed(2)
                }

                LabeledSlider {
                    id: yS
                    title: "y position"
                    from: 0; to: 1; stepSize: 0.01; value: 0.5
                    valueText: yS.value.toFixed(2)
                }

                LabeledSlider {
                    id: tS
                    title: "Time ahead"
                    from: 1; to: 30; stepSize: 1; value: 10
                    valueText: Math.round(tS.value) + " min"
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 42
                    Layout.topMargin: 8
                    radius: 10
                    opacity: page.canPredict ? 1.0 : 0.5
                    color: (predictMouse.containsMouse && page.canPredict)
                           ? Qt.lighter(Theme.accentPrimary, 1.12) : Theme.accentPrimary
                    scale: (predictMouse.pressed && page.canPredict && !Theme.reduceMotion) ? 0.96
                        : ((predictMouse.containsMouse && page.canPredict && !Theme.reduceMotion) ? 1.02 : 1.0)
                    Behavior on scale { NumberAnimation { duration: Theme.durationFast; easing.type: Theme.easingOut } }
                    Behavior on color { ColorAnimation { duration: Theme.durationFast } }

                    Text {
                        anchors.centerIn: parent
                        text: page.running ? "Predicting..." : "Predict"
                        color: Theme.isDark ? "#061024" : "#FFFFFF"
                        font.family: Theme.fontSans
                        font.pixelSize: 14
                        font.weight: Font.Bold
                    }

                    MouseArea {
                        id: predictMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: page.canPredict
                        cursorShape: Qt.PointingHandCursor
                        onClicked: page.runPredict()
                    }
                }

                Text {
                    Layout.fillWidth: true
                    visible: page.errorText !== ""
                    text: page.errorText
                    wrapMode: Text.WordWrap
                    color: page.dangerColor
                    font.family: Theme.fontSans
                    font.pixelSize: 11
                }

                Text {
                    Layout.fillWidth: true
                    visible: !page.bridgeReady
                    text: "Prediction bridge not found. Start the app with main_login.py."
                    wrapMode: Text.WordWrap
                    color: Theme.accentAmber
                    font.family: Theme.fontSans
                    font.pixelSize: 11
                }

                Item { Layout.fillHeight: true }
            }
        }

        // RIGHT: result + chart
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 18

            // Result card
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 130

                GlassPanel {
                    anchors.fill: parent
                    radius: 20
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 18
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: "PREDICTED TEMPERATURE"
                            color: Theme.textMuted
                            font.family: Theme.fontSans
                            font.pixelSize: 11
                            font.weight: Font.Bold
                            font.letterSpacing: 1.1
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            visible: page.isDemo
                            text: "● DEMO DATA  |  Unit to be confirmed"
                            color: Theme.accentAmber
                            font.family: Theme.fontSans
                            font.pixelSize: 11
                            font.weight: Font.Bold
                        }
                    }

                    Text {
                        text: page.hasResult ? page.shownPredicted.toFixed(1) + " °" + page.unit : "--- °C"
                        color: page.statusColor
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.typeDisplay
                        font.weight: Theme.weightValue
                        font.letterSpacing: Theme.spacingValue
                    }

                    Text {
                        text: page.statusText
                        color: page.statusColor
                        font.family: Theme.fontSans
                        font.pixelSize: 12
                        font.weight: Font.Bold
                    }
                }
            }

            // Chart card
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                GlassPanel {
                    anchors.fill: parent
                    radius: 20
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 18
                    spacing: 8

                    Text {
                        text: "PREDICTED TEMPERATURE PER CLICK"
                        color: Theme.textMuted
                        font.family: Theme.fontSans
                        font.pixelSize: 11
                        font.weight: Font.Bold
                        font.letterSpacing: 1.1
                    }

                    Canvas {
                        id: chart
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        property bool dark: Theme.isDark
                        property real drawProgress: 1.0
                        property int hoverIdx: -1
                        onDrawProgressChanged: requestPaint()
                        onHoverIdxChanged: requestPaint()
                        onDarkChanged: requestPaint()
                        onWidthChanged: requestPaint()
                        onHeightChanged: requestPaint()
                        Component.onCompleted: requestPaint()

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            onPositionChanged: function(mouse) {
                                var data = page.history
                                if (data.length === 0) { chart.hoverIdx = -1; return }
                                var padL = 44, padR = 12
                                var w = width - padL - padR
                                var slots = 20
                                var best = -1, bestDist = 20
                                for (var i = 0; i < data.length; i++) {
                                    var px = padL + i * w / (slots - 1)
                                    var d = Math.abs(mouse.x - px)
                                    if (d < bestDist) { bestDist = d; best = i }
                                }
                                chart.hoverIdx = best
                            }
                            onExited: chart.hoverIdx = -1
                        }

                        NumberAnimation {
                            id: chartDrawAnim
                            target: chart
                            property: "drawProgress"
                            from: 0.0
                            to: 1.0
                            duration: Theme.durationSlow
                            easing.type: Theme.easingOut
                        }

                        onPaint: {
                            var ctx = getContext("2d")
                            ctx.reset()

                            var padL = 44, padR = 12, padT = 12, padB = 24
                            var w = width - padL - padR
                            var h = height - padT - padB
                            var data = page.history
                            var minV = 40
                            var maxV = Math.max(110, page.critLimit + 10)
                            for (var i = 0; i < data.length; i++)
                                maxV = Math.max(maxV, data[i] + 10)
                            maxV = Math.ceil(maxV / 10) * 10

                            function yPos(v) { return padT + h - (v - minV) / (maxV - minV) * h }

                            // grid and y labels
                            ctx.font = "11px sans-serif"
                            ctx.lineWidth = 1
                            ctx.setLineDash([])
                            for (var v = minV; v <= maxV; v += 10) {
                                ctx.strokeStyle = Theme.isDark ? Theme.cardBorder : Theme.chartGridLight
                                ctx.beginPath()
                                ctx.moveTo(padL, yPos(v))
                                ctx.lineTo(padL + w, yPos(v))
                                ctx.stroke()
                                ctx.fillStyle = Theme.textMuted
                                ctx.fillText(v, 8, yPos(v) + 4)
                            }

                            // limit lines
                            ctx.setLineDash([6, 4])
                            ctx.lineWidth = 1.5
                            ctx.strokeStyle = Theme.accentAmber
                            ctx.beginPath()
                            ctx.moveTo(padL, yPos(page.warnLimit))
                            ctx.lineTo(padL + w, yPos(page.warnLimit))
                            ctx.stroke()
                            ctx.fillStyle = Theme.accentAmber
                            ctx.fillText("Warning " + page.warnLimit, padL + 6, yPos(page.warnLimit) - 4)

                            ctx.strokeStyle = page.dangerColor
                            ctx.beginPath()
                            ctx.moveTo(padL, yPos(page.critLimit))
                            ctx.lineTo(padL + w, yPos(page.critLimit))
                            ctx.stroke()
                            ctx.fillStyle = page.dangerColor
                            ctx.fillText("Critical " + page.critLimit, padL + 6, yPos(page.critLimit) - 4)
                            ctx.setLineDash([])

                            if (data.length === 0) {
                                ctx.fillStyle = Theme.textMuted
                                ctx.font = "13px sans-serif"
                                ctx.fillText("Press Predict to see results here", padL + w / 2 - 100, padT + h / 2)
                                return
                            }

                            // prediction line (20 slots) with smooth draw-in progress
                            var slots = 20
                            function xPos(i) { return padL + i * w / (slots - 1) }
                            var maxIdx = data.length === 1 ? 0 : (data.length - 1) * chart.drawProgress
                            var fullEnd = Math.floor(maxIdx)
                            var frac = maxIdx - fullEnd
                            ctx.strokeStyle = Theme.accentPrimary
                            ctx.lineWidth = 2.5
                            ctx.lineJoin = "round"
                            ctx.beginPath()
                            for (var j = 0; j <= Math.min(fullEnd, data.length - 1); j++) {
                                if (j === 0) ctx.moveTo(xPos(j), yPos(data[j]))
                                else ctx.lineTo(xPos(j), yPos(data[j]))
                            }
                            if (frac > 0 && fullEnd + 1 < data.length) {
                                var lx = xPos(fullEnd) + (xPos(fullEnd + 1) - xPos(fullEnd)) * frac
                                var ly = yPos(data[fullEnd]) + (yPos(fullEnd + 1) - yPos(data[fullEnd])) * frac
                                ctx.lineTo(lx, ly)
                            }
                            ctx.stroke()

                            for (var k = 0; k <= Math.min(fullEnd, data.length - 1); k++) {
                                var isHov = (k === chart.hoverIdx)
                                if (isHov) {
                                    ctx.fillStyle = Theme.accentSecondaryGlow
                                    ctx.beginPath()
                                    ctx.arc(xPos(k), yPos(data[k]), 10, 0, Math.PI * 2)
                                    ctx.fill()
                                    ctx.fillStyle = Theme.textPrimary
                                    ctx.font = "bold 11px sans-serif"
                                    ctx.fillText(data[k].toFixed(1) + " °" + page.unit, Math.min(padL + w - 48, xPos(k) + 10), Math.max(padT + 14, yPos(data[k]) - 10))
                                }
                                ctx.fillStyle = isHov ? Theme.accentSecondary : Theme.accentPrimary
                                ctx.beginPath()
                                ctx.arc(xPos(k), yPos(data[k]), isHov ? 5.5 : 3.5, 0, Math.PI * 2)
                                ctx.fill()
                            }
                        }
                    }
                }
            }
        }
    }
}
