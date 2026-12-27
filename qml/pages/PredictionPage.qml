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
    property bool validated: false
    property string resultSource: ""
    property string resultNote: ""
    property string errorText: ""

    readonly property string badgeText: page.isDemo
                                      ? "● DEMO DATA  |  Unit to be confirmed"
                                      : (!page.validated ? "● MODEL OUTPUT - NOT VALIDATED  |  Unit to be confirmed" : "")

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

    function computeYAxis(lo, hi) {
        if (!isFinite(lo) || !isFinite(hi))
            return { min: 40, max: 110, step: 10 }
        var span = hi - lo
        if (span < 1) span = Math.max(10, Math.abs(hi) * 0.2)
        var pad = span * 0.1
        var rawMin = lo - pad
        var rawMax = hi + pad
        var rawSpan = Math.max(1, rawMax - rawMin)
        var roughStep = rawSpan / 7
        var mag = Math.pow(10, Math.floor(Math.log(roughStep) / Math.LN10))
        var candidates = [1, 2, 5, 10]
        var step = mag * 10
        for (var i = 0; i < candidates.length; ++i) {
            var s = candidates[i] * mag
            var lines = (Math.ceil(rawMax / s) - Math.floor(rawMin / s)) + 1
            if (lines <= 8) {
                step = s
                break
            }
        }
        var minV = Math.floor(rawMin / step) * step
        var maxV = Math.ceil(rawMax / step) * step
        if (maxV <= minV) maxV = minV + step
        return { min: minV, max: maxV, step: step }
    }

    onWarnLimitChanged: chart.requestPaint()
    onCritLimitChanged: chart.requestPaint()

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
            page.isDemo = Boolean(result.is_demo)
            page.validated = Boolean(result.validated)
            page.resultSource = result.source !== undefined && result.source !== null ? String(result.source) : ""
            page.resultNote = result.note !== undefined && result.note !== null ? String(result.note) : ""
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
            Layout.minimumWidth: 0
            Text {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                elide: Text.ElideRight
                text: ls.title
                color: Theme.textSecondary
                font.family: Theme.fontSans
                font.pixelSize: 12
            }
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
    ScrollView {
        id: predScroll
        anchors.fill: parent
        contentWidth: availableWidth
        bottomPadding: 24
        clip: true
        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
        ScrollBar.vertical: ScrollBar {
            id: predVBar
            policy: ScrollBar.AsNeeded
            implicitWidth: 6
            padding: 0
            background: Item {}
            contentItem: Rectangle {
                radius: 3
                color: predVBar.pressed ? Theme.accentPrimary
                     : (predVBar.hovered ? Theme.textMuted
                     : (Theme.isDark ? Qt.rgba(1, 1, 1, 0.25) : Qt.rgba(20 / 255.0, 35 / 255.0, 63 / 255.0, 0.22)))
                opacity: (predVBar.active || predVBar.hovered || predVBar.pressed) ? 0.95 : 0.45
                Behavior on opacity { NumberAnimation { duration: Theme.durationFast } }
            }
        }

    GridLayout {
        id: predGrid
        width: predScroll.availableWidth
        height: Math.max(implicitHeight, predScroll.availableHeight)
        columns: predScroll.availableWidth < 900 ? 1 : 2
        columnSpacing: 18
        rowSpacing: 18

        // LEFT: inputs
        Item {
            Layout.fillWidth: predGrid.columns === 1
            Layout.preferredWidth: predGrid.columns === 1 ? -1 : 300
            Layout.minimumWidth: 0
            Layout.fillHeight: predGrid.columns === 2
            implicitHeight: inputsCol.implicitHeight + 36
            Layout.minimumHeight: inputsCol.implicitHeight + 36

            GlassPanel {
                anchors.fill: parent
                radius: 20
            }

            ColumnLayout {
                id: inputsCol
                anchors.fill: parent
                anchors.margins: 18
                spacing: 12

                Text {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    elide: Text.ElideRight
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
                    from: 0; to: 0.5; stepSize: 0.005; value: 0.25
                    valueText: xS.value.toFixed(3)
                }

                LabeledSlider {
                    id: yS
                    title: "y position"
                    from: 0; to: 0.5; stepSize: 0.005; value: 0.25
                    valueText: yS.value.toFixed(3)
                }

                LabeledSlider {
                    id: tS
                    title: "Time (s)"
                    from: 0; to: 10; stepSize: 0.5; value: 5
                    valueText: tS.value.toFixed(1) + " s"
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
            Layout.fillHeight: predGrid.columns === 2
            Layout.minimumWidth: 0
            spacing: 18

            // Result card
            Item {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                implicitHeight: resultCol.implicitHeight + 36
                Layout.preferredHeight: Math.max(130, resultCol.implicitHeight + 36)
                Layout.minimumHeight: resultCol.implicitHeight + 36

                GlassPanel {
                    anchors.fill: parent
                    radius: 20
                }

                ColumnLayout {
                    id: resultCol
                    anchors.fill: parent
                    anchors.margins: 18
                    spacing: 6

                    GridLayout {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        columns: resultCol.width < 400 ? 1 : 2
                        columnSpacing: 12
                        rowSpacing: 4

                        Text {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            wrapMode: Text.WordWrap
                            text: "PREDICTED TEMPERATURE"
                            color: Theme.textMuted
                            font.family: Theme.fontSans
                            font.pixelSize: 11
                            font.weight: Font.Bold
                            font.letterSpacing: 1.1
                        }
                        Text {
                            visible: page.badgeText !== ""
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            horizontalAlignment: resultCol.width < 400 ? Text.AlignLeft : Text.AlignRight
                            wrapMode: Text.WordWrap
                            text: page.badgeText
                            color: Theme.accentAmber
                            font.family: Theme.fontSans
                            font.pixelSize: 11
                            font.weight: Font.Bold
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        elide: Text.ElideRight
                        text: page.hasResult ? page.shownPredicted.toFixed(1) + " °" + page.unit : "--- °C"
                        color: page.statusColor
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.typeDisplay
                        font.weight: Theme.weightValue
                        font.letterSpacing: Theme.spacingValue
                    }

                    Text {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        wrapMode: Text.WordWrap
                        text: page.statusText
                        color: page.statusColor
                        font.family: Theme.fontSans
                        font.pixelSize: 12
                        font.weight: Font.Bold
                    }

                    Text {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        wrapMode: Text.WordWrap
                        text: "Status uses demo limits (75 / 90)"
                        color: Theme.textMuted
                        font.family: Theme.fontSans
                        font.pixelSize: 11
                    }

                    Text {
                        visible: page.resultNote !== ""
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        wrapMode: Text.WordWrap
                        text: page.resultNote
                        color: Theme.textSecondary
                        font.family: Theme.fontSans
                        font.pixelSize: 11
                    }
                }
            }

            // Chart card
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumWidth: 0
                Layout.minimumHeight: 240
                Layout.preferredHeight: predGrid.columns === 1 ? 260 : -1
                clip: true

                GlassPanel {
                    anchors.fill: parent
                    radius: 20
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 18
                    spacing: 8

                    Text {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        wrapMode: Text.WordWrap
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
                                var padL = 48, padR = 12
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

                            var padL = 48, padR = 12, padT = 12, padB = 24
                            var w = width - padL - padR
                            var h = height - padT - padB
                            var data = page.history
                            var lo = Math.min(page.warnLimit, page.critLimit)
                            var hi = Math.max(page.warnLimit, page.critLimit)
                            for (var i = 0; i < data.length; i++) {
                                if (data[i] < lo) lo = data[i]
                                if (data[i] > hi) hi = data[i]
                            }
                            var ax = page.computeYAxis(lo, hi)
                            var minV = ax.min
                            var maxV = ax.max
                            var step = ax.step

                            function yPos(v) { return padT + h - (v - minV) / (maxV - minV) * h }

                            // grid and y labels
                            ctx.font = "11px sans-serif"
                            ctx.lineWidth = 1
                            ctx.setLineDash([])
                            ctx.textAlign = "right"
                            for (var v = minV; v <= maxV + step * 0.001; v += step) {
                                ctx.strokeStyle = Theme.isDark ? Theme.cardBorder : Theme.chartGridLight
                                ctx.beginPath()
                                ctx.moveTo(padL, yPos(v))
                                ctx.lineTo(padL + w, yPos(v))
                                ctx.stroke()
                                ctx.fillStyle = Theme.textMuted
                                ctx.fillText(Math.round(v), padL - 8, yPos(v) + 4)
                            }
                            ctx.textAlign = "left"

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
}
