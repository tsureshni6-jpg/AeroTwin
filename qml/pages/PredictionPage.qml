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

    property bool hasCurve: false
    property var curveTimes: []
    property var curveValues: []
    property string curveUnit: "C"
    property bool curveIsDemo: true
    property bool curveValidated: false
    property string curveNote: ""

    readonly property string badgeText: page.isDemo
                                      ? "● DEMO DATA  |  Unit to be confirmed"
                                      : (!page.validated ? "● MODEL OUTPUT - NOT VALIDATED  |  Unit to be confirmed" : "")
    readonly property string curveBadgeText: page.curveIsDemo
                                           ? "● DEMO DATA  |  Unit to be confirmed"
                                           : (!page.curveValidated ? "● MODEL OUTPUT - NOT VALIDATED  |  Unit to be confirmed" : "")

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

    function computeCurveYAxis(lo, hi) {
        if (!isFinite(lo) || !isFinite(hi))
            return { min: 40, max: 110, step: 10 }
        var span = hi - lo
        if (span < 0.001) span = Math.max(0.1, Math.abs(hi) * 0.01)
        var pad = span * 0.15
        var rawMin = lo - pad
        var rawMax = hi + pad
        var rawSpan = Math.max(0.001, rawMax - rawMin)
        var roughStep = rawSpan / 6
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
        predictionBridge.runCurve(xS.value, yS.value)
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

        function onCurveReady(result) {
            page.curveTimes = result.times ? result.times : []
            page.curveValues = result.values ? result.values : []
            page.curveUnit = result.unit !== undefined && result.unit !== null ? String(result.unit) : "C"
            page.curveIsDemo = Boolean(result.is_demo)
            page.curveValidated = Boolean(result.validated)
            page.curveNote = result.note !== undefined && result.note !== null ? String(result.note) : ""
            page.hasCurve = page.curveTimes.length > 0 && page.curveValues.length > 0
            curveChart.requestPaint()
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

            // Charts row (stacks vertically when window is narrow)
            GridLayout {
                id: chartsGrid
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumWidth: 0
                columns: predGrid.columns === 1 || chartsGrid.width < 680 ? 1 : 2
                columnSpacing: 18
                rowSpacing: 18

            // Chart card
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumWidth: 0
                Layout.preferredWidth: chartsGrid.columns === 2 ? 1 : -1
                Layout.minimumHeight: 240
                Layout.preferredHeight: chartsGrid.columns === 1 ? 260 : -1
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
                                var padL = 56, padR = 12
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

                            var padL = 56, padR = 12, padT = 12, padB = 24
                            var w = width - padL - padR
                            var h = height - padT - padB
                            var data = page.history
                            var lo = Math.min(page.warnLimit, page.critLimit)
                            var hi = Math.max(page.warnLimit, page.critLimit)
                            if (data.length > 0) {
                                lo = data[0]
                                hi = data[0]
                                for (var i = 1; i < data.length; i++) {
                                    if (data[i] < lo) lo = data[i]
                                    if (data[i] > hi) hi = data[i]
                                }
                            }
                            var ax = data.length > 0 ? page.computeCurveYAxis(lo, hi) : page.computeYAxis(lo, hi)
                            var minV = ax.min
                            var maxV = ax.max
                            var step = ax.step
                            var decimals = step >= 1 ? 0 : Math.min(4, Math.max(1, Math.ceil(-Math.log(step) / Math.LN10)))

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
                                var dispV = Math.abs(v) < 1e-9 ? 0 : v
                                ctx.fillText(dispV.toFixed(decimals), padL - 8, yPos(v) + 4)
                            }
                            ctx.textAlign = "left"

                            // limit lines (drawn only when within the visible Y range)
                            ctx.setLineDash([6, 4])
                            ctx.lineWidth = 1.5
                            if (page.warnLimit >= minV && page.warnLimit <= maxV) {
                                ctx.strokeStyle = Theme.accentAmber
                                ctx.beginPath()
                                ctx.moveTo(padL, yPos(page.warnLimit))
                                ctx.lineTo(padL + w, yPos(page.warnLimit))
                                ctx.stroke()
                                ctx.fillStyle = Theme.accentAmber
                                ctx.fillText("Warning " + page.warnLimit, padL + 6, yPos(page.warnLimit) - 4)
                            }

                            if (page.critLimit >= minV && page.critLimit <= maxV) {
                                ctx.strokeStyle = page.dangerColor
                                ctx.beginPath()
                                ctx.moveTo(padL, yPos(page.critLimit))
                                ctx.lineTo(padL + w, yPos(page.critLimit))
                                ctx.stroke()
                                ctx.fillStyle = page.dangerColor
                                ctx.fillText("Critical " + page.critLimit, padL + 6, yPos(page.critLimit) - 4)
                            }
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
                                    var valDecimals = Math.max(1, decimals)
                                    ctx.fillText(data[k].toFixed(valDecimals) + " °" + page.unit, Math.min(padL + w - 56, xPos(k) + 10), Math.max(padT + 14, yPos(data[k]) - 10))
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

            // Prediction over time chart card
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumWidth: 0
                Layout.preferredWidth: chartsGrid.columns === 2 ? 1 : -1
                Layout.minimumHeight: 240
                Layout.preferredHeight: chartsGrid.columns === 1 ? 260 : -1
                clip: true

                GlassPanel {
                    anchors.fill: parent
                    radius: 20
                }

                ColumnLayout {
                    id: curveCol
                    anchors.fill: parent
                    anchors.margins: 18
                    spacing: 8

                    GridLayout {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        columns: curveCol.width < 420 ? 1 : 2
                        columnSpacing: 12
                        rowSpacing: 4

                        Text {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            wrapMode: Text.WordWrap
                            text: "PREDICTION OVER TIME (0 TO 10 S)"
                            color: Theme.textMuted
                            font.family: Theme.fontSans
                            font.pixelSize: 11
                            font.weight: Font.Bold
                            font.letterSpacing: 1.1
                        }
                        Text {
                            visible: page.curveBadgeText !== ""
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            horizontalAlignment: curveCol.width < 420 ? Text.AlignLeft : Text.AlignRight
                            wrapMode: Text.WordWrap
                            text: page.curveBadgeText
                            color: Theme.accentAmber
                            font.family: Theme.fontSans
                            font.pixelSize: 11
                            font.weight: Font.Bold
                        }
                    }

                    Canvas {
                        id: curveChart
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        property bool dark: Theme.isDark
                        property real selectedTime: tS.value
                        onSelectedTimeChanged: requestPaint()
                        onDarkChanged: requestPaint()
                        onWidthChanged: requestPaint()
                        onHeightChanged: requestPaint()
                        Component.onCompleted: requestPaint()

                        onPaint: {
                            var ctx = getContext("2d")
                            ctx.reset()

                            var padL = 56, padR = 16, padT = 18, padB = 30
                            var w = width - padL - padR
                            var h = height - padT - padB
                            if (w <= 0 || h <= 0) return

                            var times = page.curveTimes
                            var values = page.curveValues
                            var hasData = times.length > 0 && values.length === times.length

                            var lo = Math.min(page.warnLimit, page.critLimit)
                            var hi = Math.max(page.warnLimit, page.critLimit)
                            if (hasData) {
                                lo = values[0]
                                hi = values[0]
                                for (var i = 1; i < values.length; i++) {
                                    if (values[i] < lo) lo = values[i]
                                    if (values[i] > hi) hi = values[i]
                                }
                            }
                            var ax = hasData ? page.computeCurveYAxis(lo, hi) : page.computeYAxis(lo, hi)
                            var minV = ax.min
                            var maxV = ax.max
                            var step = ax.step
                            var decimals = step >= 1 ? 0 : Math.min(4, Math.max(1, Math.ceil(-Math.log(step) / Math.LN10)))

                            function xPos(t) { return padL + (t / 10.0) * w }
                            function yPos(v) { return padT + h - (v - minV) / (maxV - minV) * h }

                            // y-axis unit label
                            ctx.font = "10px sans-serif"
                            ctx.fillStyle = Theme.textMuted
                            ctx.textAlign = "right"
                            ctx.fillText("°" + page.curveUnit, padL - 8, padT - 6)

                            // horizontal grid and y labels
                            ctx.font = "11px sans-serif"
                            ctx.lineWidth = 1
                            ctx.setLineDash([])
                            for (var v = minV; v <= maxV + step * 0.001; v += step) {
                                var y = yPos(v)
                                ctx.strokeStyle = Theme.isDark ? Theme.cardBorder : Theme.chartGridLight
                                ctx.beginPath()
                                ctx.moveTo(padL, y)
                                ctx.lineTo(padL + w, y)
                                ctx.stroke()
                                ctx.fillStyle = Theme.textMuted
                                var dispV = Math.abs(v) < 1e-9 ? 0 : v
                                var yLabel = dispV.toFixed(decimals)
                                ctx.fillText(yLabel, padL - 8, y + 4)
                            }

                            // x-axis ticks (0 to 10 s)
                            ctx.textAlign = "center"
                            for (var tx = 0; tx <= 10; tx += 2) {
                                var xp = xPos(tx)
                                ctx.strokeStyle = Theme.isDark ? Theme.cardBorder : Theme.chartGridLight
                                ctx.beginPath()
                                ctx.moveTo(xp, padT)
                                ctx.lineTo(xp, padT + h)
                                ctx.stroke()
                                ctx.fillStyle = Theme.textMuted
                                ctx.fillText(tx + " s", xp, padT + h + 16)
                            }

                            ctx.textAlign = "left"

                            if (!hasData) {
                                ctx.fillStyle = Theme.textMuted
                                ctx.font = "13px sans-serif"
                                ctx.textAlign = "center"
                                ctx.fillText("Press Predict to see curve here", padL + w / 2, padT + h / 2)
                                ctx.textAlign = "left"
                                return
                            }

                            // vertical line at selected time
                            var selT = Math.max(0, Math.min(10, curveChart.selectedTime))
                            var selX = xPos(selT)
                            ctx.setLineDash([4, 4])
                            ctx.strokeStyle = Theme.accentSecondary
                            ctx.lineWidth = 1.5
                            ctx.beginPath()
                            ctx.moveTo(selX, padT)
                            ctx.lineTo(selX, padT + h)
                            ctx.stroke()
                            ctx.setLineDash([])

                            // prediction curve line
                            ctx.strokeStyle = Theme.accentPrimary
                            ctx.lineWidth = 2.5
                            ctx.lineJoin = "round"
                            ctx.beginPath()
                            for (var j = 0; j < times.length; j++) {
                                var px = xPos(times[j])
                                var py = yPos(values[j])
                                if (j === 0) ctx.moveTo(px, py)
                                else ctx.lineTo(px, py)
                            }
                            ctx.stroke()

                            // interpolate temperature at selected time
                            var selVal = values[0]
                            if (selT >= times[times.length - 1]) {
                                selVal = values[values.length - 1]
                            } else {
                                for (var m = 0; m < times.length - 1; m++) {
                                    if (selT >= times[m] && selT <= times[m + 1]) {
                                        var dt = times[m + 1] - times[m]
                                        var frac = dt > 0 ? (selT - times[m]) / dt : 0
                                        selVal = values[m] + (values[m + 1] - values[m]) * frac
                                        break
                                    }
                                }
                            }
                            var selY = yPos(selVal)

                            // dot marker at selected time
                            ctx.fillStyle = Theme.accentSecondaryGlow
                            ctx.beginPath()
                            ctx.arc(selX, selY, 10, 0, Math.PI * 2)
                            ctx.fill()

                            ctx.fillStyle = Theme.accentSecondary
                            ctx.beginPath()
                            ctx.arc(selX, selY, 5, 0, Math.PI * 2)
                            ctx.fill()

                            // value label near marker
                            ctx.fillStyle = Theme.textPrimary
                            ctx.font = "bold 11px sans-serif"
                            var valDecimals = Math.max(1, decimals)
                            var label = selVal.toFixed(valDecimals) + " °" + page.curveUnit + " @ " + selT.toFixed(1) + " s"
                            var alignRight = selX > padL + w * 0.65
                            ctx.textAlign = alignRight ? "right" : "left"
                            var labelX = alignRight ? selX - 10 : selX + 10
                            var labelY = Math.max(padT + 14, selY - 10)
                            ctx.fillText(label, labelX, labelY)
                            ctx.textAlign = "left"
                        }
                    }

                    Text {
                        visible: page.curveNote !== ""
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        wrapMode: Text.WordWrap
                        text: page.curveNote
                        color: Theme.textSecondary
                        font.family: Theme.fontSans
                        font.pixelSize: 11
                    }
                }
            }

            }
        }
    }
    }
}
