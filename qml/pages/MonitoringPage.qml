import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtGraphs
import ".."
import "../components"

Item {
    id: page
    readonly property bool hasFeed: (typeof tempFeed !== "undefined" && tempFeed !== null)
    readonly property bool hasViewerLauncher: (typeof viewerLauncher !== "undefined" && viewerLauncher !== null)
    property string viewerStatus: ""
    property int blade: 0
    property real warn: hasFeed ? tempFeed.warnLimit : 75
    property real danger: hasFeed ? tempFeed.dangerLimit : 90
    property real startEpoch: hasFeed ? tempFeed.startEpoch : Date.now() / 1000
    property real latest: 0
    property real shownLatest: latest
    Behavior on shownLatest { NumberAnimation { duration: Theme.durationSlow; easing.type: Theme.easingOut } }
    readonly property color dangerColor: Theme.statusCritical
    readonly property color warnColor: Theme.statusWarning
    readonly property color normalColor: Theme.statusNormal
    readonly property color seriesColor: Theme.accentPrimary
    readonly property color statusColor:
        latest >= danger ? dangerColor : (latest >= warn ? warnColor : normalColor)

    function secondsNow() { return Date.now() / 1000 - startEpoch }

    function computeYAxis(lo, hi) {
        if (!isFinite(lo) || !isFinite(hi))
            return { min: 40, max: 110, step: 10 }
        var span = hi - lo
        if (span < 1) span = Math.max(10, Math.abs(hi) * 0.2)
        var pad = span * 0.1
        var rawMin = lo - pad
        var rawMax = hi + pad
        var niceSteps = [1, 2, 5, 10, 20, 50, 100]
        var step = niceSteps[niceSteps.length - 1]
        for (var i = 0; i < niceSteps.length; ++i) {
            var s = niceSteps[i]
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

    function updateYAxis() {
        var lo = Math.min(page.warn, page.danger)
        var hi = Math.max(page.warn, page.danger)
        for (var i = 0; i < line.count; ++i) {
            var pt = line.at(i)
            if (pt.x < xAxis.min) continue
            if (pt.y < lo) lo = pt.y
            if (pt.y > hi) hi = pt.y
        }
        var ax = computeYAxis(lo, hi)
        if (yAxis.min !== ax.min) yAxis.min = ax.min
        if (yAxis.max !== ax.max) yAxis.max = ax.max
        if (yAxis.tickInterval !== ax.step) yAxis.tickInterval = ax.step
    }

    function loadHistory() { // fill the line with what we already know
        line.clear()
        if (!hasFeed) return
        var h = tempFeed.history(blade)
        for (var i = 0; i < h.length; ++i) line.append(h[i][0], h[i][1])
        if (h.length > 0) latest = h[h.length - 1][1]
        updateYAxis()
    }
    onBladeChanged: loadHistory()
    Component.onCompleted: loadHistory()


    Connections {           // one new point every update
        target: page.hasFeed ? tempFeed : null
        function onReading(index, value) {
            if (index !== page.blade) return
            var t = page.secondsNow()
            page.latest = value
            line.append(t, value)
            while (line.count > 0 && line.at(0).x < t - 70) line.remove(0)
        }
    }
    Connections {
        target: page.hasViewerLauncher ? viewerLauncher : null
        function onStatusChanged(message) {
            page.viewerStatus = message
            viewerToastTimer.restart()
        }
    }
    Timer {
        id: viewerToastTimer
        interval: 4000
        repeat: false
        onTriggered: page.viewerStatus = ""
    }
    Timer {                 // slides the 60 second window smoothly
        interval: 33
        repeat: true
        running: page.visible
        onTriggered: {
            var t = page.secondsNow()
            xAxis.max = t
            xAxis.min = t - 60
            warnLine.replace(0, xAxis.min, page.warn)
            warnLine.replace(1, xAxis.max, page.warn)
            dangerLine.replace(0, xAxis.min, page.danger)
            dangerLine.replace(1, xAxis.max, page.danger)
            page.updateYAxis()
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theme.isCompact ? 12 : 20
        spacing: 14

        // Header bar (wraps cleanly below ~900 px; page title already shown in top bar)
        Flow {
            id: headerFlow
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            z: 10
            spacing: 12

            Row {
                spacing: 8
                anchors.verticalCenter: undefined

                Rectangle {
                    width: 10
                    height: 10
                    radius: 5
                    color: page.normalColor
                    anchors.verticalCenter: parent.verticalCenter
                    opacity: Theme.reduceMotion ? 1.0 : 0.9

                    SequentialAnimation on opacity {
                        running: !Theme.reduceMotion && page.visible
                        loops: Animation.Infinite
                        NumberAnimation { to: 0.28; duration: 700; easing.type: Theme.easingOut }
                        NumberAnimation { to: 1.0; duration: 700; easing.type: Theme.easingOut }
                    }
                }
                Text {
                    text: "LIVE"
                    color: page.normalColor
                    font.family: Theme.fontSans
                    font.pixelSize: Theme.typeCaption
                    font.weight: Font.Bold
                    font.letterSpacing: 1.1
                    anchors.verticalCenter: parent.verticalCenter
                }
                Text {
                    text: "· Blade temperature, last 60 seconds"
                    color: Theme.textSecondary
                    font.family: Theme.fontSans
                    font.pixelSize: 13
                    elide: Text.ElideRight
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, Math.max(0, headerFlow.width - 70))
                }
            }

            Item {
                id: viewerBtnWrap
                visible: page.hasViewerLauncher
                z: 10
                width: viewerBtnRow.implicitWidth + 24
                height: 34

                GlassPanel {
                    anchors.fill: parent
                    radius: Theme.radiusControl
                    hovered: viewerBtnMouse.containsMouse
                    fillColor: viewerBtnMouse.pressed ? Theme.glassFillInner
                        : (viewerBtnMouse.containsMouse ? Theme.glassFillElevated : Theme.glassFill)
                    borderColor: viewerBtnMouse.containsMouse ? Theme.glassBorderHover : Theme.glassBorder
                }

                Row {
                    id: viewerBtnRow
                    anchors.centerIn: parent
                    spacing: Theme.spaceSm

                    Canvas {
                        id: cubeIcon
                        width: 14
                        height: 14
                        anchors.verticalCenter: parent.verticalCenter
                        antialiasing: true
                        onPaint: {
                            var ctx = getContext("2d")
                            ctx.reset()
                            ctx.strokeStyle = String(Theme.accentPrimary)
                            ctx.lineWidth = 1.4
                            ctx.lineJoin = "round"
                            ctx.lineCap = "round"
                            // Isometric cube outline
                            ctx.beginPath()
                            ctx.moveTo(7, 1.5)
                            ctx.lineTo(12.2, 4.3)
                            ctx.lineTo(12.2, 9.7)
                            ctx.lineTo(7, 12.5)
                            ctx.lineTo(1.8, 9.7)
                            ctx.lineTo(1.8, 4.3)
                            ctx.closePath()
                            ctx.stroke()
                            // Inner edges meeting at center
                            ctx.beginPath()
                            ctx.moveTo(1.8, 4.3)
                            ctx.lineTo(7, 7.1)
                            ctx.lineTo(12.2, 4.3)
                            ctx.moveTo(7, 7.1)
                            ctx.lineTo(7, 12.5)
                            ctx.stroke()
                        }
                        Component.onCompleted: requestPaint()
                        Connections {
                            target: Theme
                            function onIsDarkChanged() { cubeIcon.requestPaint() }
                        }
                    }

                    Text {
                        text: "Open 3D Thermal Viewer"
                        color: Theme.textPrimary
                        font.family: Theme.fontSans
                        font.pixelSize: Theme.typeBody
                        font.weight: Font.Medium
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }

                scale: viewerBtnMouse.pressed ? 0.98 : 1.0
                Behavior on scale {
                    NumberAnimation { duration: Theme.durationFast; easing.type: Theme.easingOut }
                }

                MouseArea {
                    id: viewerBtnMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (page.hasViewerLauncher)
                            viewerLauncher.openViewer()
                    }
                }

                TextMetrics {
                    id: viewerToastMetrics
                    font.family: Theme.fontSans
                    font.pixelSize: Theme.typeCaption
                    text: page.viewerStatus
                }

                Item {
                    id: viewerToast
                    z: 20
                    visible: opacity > 0.01
                    opacity: page.viewerStatus.length > 0 ? 1.0 : 0.0
                    anchors.top: parent.bottom
                    anchors.topMargin: Theme.spaceSm
                    anchors.left: parent.left
                    width: Math.min(340, Math.max(120, Math.ceil(viewerToastMetrics.advanceWidth) + 24))
                    height: viewerToastText.implicitHeight + 14

                    Behavior on opacity {
                        NumberAnimation { duration: Theme.durationNormal; easing.type: Theme.easingOut }
                    }

                    GlassPanel {
                        anchors.fill: parent
                        radius: Theme.radiusSm
                        fillColor: Theme.tooltipBg
                        borderColor: Theme.tooltipBorder
                    }

                    Text {
                        id: viewerToastText
                        anchors.centerIn: parent
                        width: parent.width - 20
                        text: page.viewerStatus
                        color: Theme.textPrimary
                        font.family: Theme.fontSans
                        font.pixelSize: Theme.typeCaption
                        wrapMode: Text.WordWrap
                        horizontalAlignment: Text.AlignLeft
                    }
                }
            }

            Row {
                spacing: 8
                Text {
                    text: "Blade"
                    color: Theme.textSecondary
                    font.family: Theme.fontSans
                    font.pixelSize: 13
                    anchors.verticalCenter: parent.verticalCenter
                }
                ComboBox {
                    width: Math.min(150, Math.max(100, headerFlow.width - 50))
                    model: page.hasFeed ? tempFeed.names : ["Blade_01"]
                    onActivated: page.blade = currentIndex
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            spacing: 14
            Item {
                Layout.preferredWidth: Math.min(220, Math.max(150, page.width * 0.36))
                Layout.minimumWidth: 140
                implicitHeight: 90

                GlassPanel {
                    anchors.fill: parent
                    radius: 20
                    borderColor: page.statusColor
                    shadowColor: page.latest >= page.danger ? Theme.statusCriticalGlow
                        : (page.latest >= page.warn ? Theme.statusWarningGlow : Theme.statusNormalGlow)
                }

                // Pulsing critical halo when live reading exceeds danger limit
                Rectangle {
                    z: -1
                    anchors.fill: parent
                    anchors.margins: -4
                    radius: 24
                    color: "transparent"
                    border.width: 2
                    border.color: Theme.statusCriticalGlow
                    visible: page.latest >= page.danger
                    opacity: Theme.reduceMotion ? 0.85 : 0.4

                    SequentialAnimation on opacity {
                        running: page.latest >= page.danger && !Theme.reduceMotion && page.visible
                        loops: Animation.Infinite
                        NumberAnimation { to: 1.0; duration: 650; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 0.25; duration: 650; easing.type: Easing.InOutSine }
                    }
                }

                Column {
                    anchors.centerIn: parent
                    Text {
                        text: page.shownLatest.toFixed(1) + " \u00B0C"
                        color: page.statusColor
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.typeValue
                        font.weight: Theme.weightValue
                        font.letterSpacing: Theme.spacingValue
                    }
                    Text {
                        text: page.latest >= page.danger ? "DANGER"
                        : (page.latest >= page.warn ? "HIGH" : "NORMAL")
                        color: page.statusColor
                        font.pixelSize: 12
                        font.bold: true
                    }
                }
            }
            Text {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                wrapMode: Text.WordWrap
                text: "Yellow line = warning limit (" + page.warn + " \u00B0C)\n"
                    + "Red line = danger limit (" + page.danger + " \u00B0C)\n"
                    + "Horizontal axis = seconds since the app started"
                color: Theme.textSecondary
                font.pixelSize: 12
            }
        }
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumWidth: 0
            Layout.minimumHeight: 200
            clip: true

            GlassPanel {
                anchors.fill: parent
                radius: Theme.isDark ? 22 : Theme.radiusCardScaled
            }

            GraphsView {
                anchors.fill: parent
                anchors.margins: 12
                clip: true
                axisX: ValueAxis {
                    id: xAxis
                    min: -60
                    max: 0
                    tickInterval: 10
                    labelDecimals: 0
                }
                axisY: ValueAxis {
                    id: yAxis
                    min: 40
                    max: 110
                    tickInterval: 10
                    labelDecimals: 0
                }
                theme: GraphsTheme {
                    colorScheme: Theme.isDark ? GraphsTheme.ColorScheme.Dark : GraphsTheme.ColorScheme.Light
                    seriesColors: [page.seriesColor, page.warnColor, page.dangerColor]
                    grid.mainColor: Theme.isDark ? "#33FFFFFF" : Theme.chartGridLight
                    grid.subColor: Theme.isDark ? "#14FFFFFF" : Theme.chartSubGridLight
                    axisX.labelTextColor: Theme.textSecondary
                    axisY.labelTextColor: Theme.textSecondary
                }
                LineSeries { id: line; width: 3; color: page.seriesColor }
                LineSeries {
                    id: warnLine
                    width: 2
                    color: page.warnColor
                    XYPoint { x: 0; y: 75 }
                    XYPoint { x: 60; y: 75 }
                }
                LineSeries {
                    id: dangerLine
                    width: 2
                    color: page.dangerColor
                    XYPoint { x: 0; y: 90 }
                    XYPoint { x: 60; y: 90 }
                }
            }
        }
    }
}
