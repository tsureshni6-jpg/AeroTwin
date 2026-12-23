import QtQuick
import ".."

Item {
    id: fieldRoot

    property string colormap: "viridis"       // "viridis" | "error"
    property string fieldMode: "Velocity u, v"// "Velocity u, v" | "Pressure p" | "Streamlines"
    property bool isCylinder: false
    property bool isPrediction: false
    property bool showStreamlines: false
    property bool showCrosshair: false
    property bool interactive: false
    property real crosshairNormX: 0.56
    property real crosshairNormY: 0.44
    property int gridCols: 120
    property int gridRows: 90

    signal pointSampled(real normX, real normY)

    onColormapChanged: canvas.requestPaint()
    onFieldModeChanged: canvas.requestPaint()
    onIsCylinderChanged: canvas.requestPaint()
    onShowStreamlinesChanged: canvas.requestPaint()
    onWidthChanged: canvas.requestPaint()
    onHeightChanged: canvas.requestPaint()

    Connections {
        target: Theme
        function onIsDarkChanged() { canvas.requestPaint() }
    }

    function viridisColor(t) {
        var x = Math.max(0.0, Math.min(1.0, t))
        // 5-stop Viridis perceptual palette
        var stops = [
            [68, 1, 84],
            [59, 82, 139],
            [33, 145, 140],
            [94, 201, 98],
            [253, 231, 37]
        ]
        var idx = x * 4.0
        var i0 = Math.min(3, Math.floor(idx))
        var f = idx - i0
        var r = Math.round(stops[i0][0] + f * (stops[i0 + 1][0] - stops[i0][0]))
        var g = Math.round(stops[i0][1] + f * (stops[i0 + 1][1] - stops[i0][1]))
        var b = Math.round(stops[i0][2] + f * (stops[i0 + 1][2] - stops[i0][2]))
        return "rgb(" + r + "," + g + "," + b + ")"
    }

    function errorColor(t) {
        var x = Math.max(0.0, Math.min(1.0, t))
        // Dark red -> crimson -> orange -> warm gold
        var stops = [
            [45, 4, 8],
            [138, 18, 22],
            [214, 72, 24],
            [247, 168, 52],
            [254, 240, 165]
        ]
        var idx = x * 4.0
        var i0 = Math.min(3, Math.floor(idx))
        var f = idx - i0
        var r = Math.round(stops[i0][0] + f * (stops[i0 + 1][0] - stops[i0][0]))
        var g = Math.round(stops[i0][1] + f * (stops[i0 + 1][1] - stops[i0][1]))
        var b = Math.round(stops[i0][2] + f * (stops[i0 + 1][2] - stops[i0][2]))
        return "rgb(" + r + "," + g + "," + b + ")"
    }

    Rectangle {
        id: clipFrame
        anchors.fill: parent
        radius: 10
        color: Theme.isDark ? Theme.flowCanvasBgDark : Theme.flowCanvasBgLight
        clip: true

        Canvas {
            id: canvas
            anchors.fill: parent

            onPaint: {
                var ctx = getContext("2d")
                var w = width
                var h = height
                if (w <= 2 || h <= 2) return
                ctx.clearRect(0, 0, w, h)

                var cols = fieldRoot.gridCols
                var rows = fieldRoot.gridRows
                var cellW = w / cols
                var cellH = h / rows

                for (var r = 0; r < rows; r++) {
                    var ny = (r + 0.5) / rows
                    for (var c = 0; c < cols; c++) {
                        var nx = (c + 0.5) / cols
                        var s = AppState.sampleField(nx, ny)

                        var val = 0.0
                        if (fieldRoot.colormap === "error") {
                            var maxErr = fieldRoot.isCylinder ? 0.018 : 0.0067
                            val = s.err / maxErr
                            ctx.fillStyle = fieldRoot.errorColor(val)
                        } else if (fieldRoot.fieldMode === "Pressure p") {
                            // Normalize pressure smoothly
                            val = (s.p + 0.5) / 1.1
                            ctx.fillStyle = fieldRoot.viridisColor(val)
                        } else {
                            var magVal = fieldRoot.isPrediction ? s.pred : s.mag
                            var maxMag = fieldRoot.isCylinder ? 2.2 : 2.63
                            val = magVal / maxMag
                            ctx.fillStyle = fieldRoot.viridisColor(val)
                        }

                        ctx.fillRect(c * cellW - 0.5, r * cellH - 0.5, cellW + 1.2, cellH + 1.2)
                    }
                }

                // Streamlines overlay
                if (fieldRoot.showStreamlines || fieldRoot.fieldMode === "Streamlines") {
                    ctx.save()
                    ctx.strokeStyle = "rgba(255, 255, 255, 0.42)"
                    ctx.lineWidth = 1.25

                    var numLines = 9
                    for (var li = 0; li < numLines; li++) {
                        var startY = 0.08 + (li / (numLines - 1)) * 0.84
                        var px = 0.0
                        var py = startY
                        ctx.beginPath()
                        ctx.moveTo(px * w, py * h)
                        for (var step = 0; step < 36; step++) {
                            var samp = AppState.sampleField(px, py)
                            var sp = Math.sqrt(samp.u * samp.u + samp.v * samp.v) + 1e-4
                            var dx = (samp.u / sp) * 0.03
                            var dy = -(samp.v / sp) * 0.03
                            px += dx
                            py += dy
                            if (px > 1.02 || px < -0.02 || py > 1.02 || py < -0.02) break
                            ctx.lineTo(px * w, py * h)
                        }
                        ctx.stroke()
                    }
                    ctx.restore()
                }

                // Cylinder obstacle mask when Cylinder benchmark is active
                if (fieldRoot.isCylinder) {
                    var cxNorm = (0.25 - AppState.domainXMin) / (AppState.domainXMax - AppState.domainXMin)
                    var cyNorm = 0.5
                    var radPx = Math.min(w, h) * 0.135
                    ctx.save()
                    ctx.beginPath()
                    ctx.arc(cxNorm * w, cyNorm * h, radPx, 0, Math.PI * 2)
                    ctx.fillStyle = Theme.isDark ? Theme.flowObstacleBgDark : Theme.textSecondary
                    ctx.fill()
                    ctx.lineWidth = 1.5
                    ctx.strokeStyle = "rgba(186, 230, 253, 0.7)"
                    ctx.stroke()
                    ctx.restore()
                }
            }
        }

        // Synced Crosshair Overlay
        Item {
            id: crosshairItem
            visible: fieldRoot.showCrosshair
            x: Math.max(0, Math.min(parent.width, fieldRoot.crosshairNormX * parent.width))
            y: Math.max(0, Math.min(parent.height, fieldRoot.crosshairNormY * parent.height))

            Rectangle {
                width: 18
                height: 1.5
                color: Theme.isDark ? Theme.flowCrosshairDark : Theme.flowCrosshairLight
                anchors.centerIn: parent
            }
            Rectangle {
                width: 1.5
                height: 18
                color: Theme.isDark ? Theme.flowCrosshairDark : Theme.flowCrosshairLight
                anchors.centerIn: parent
            }
            Rectangle {
                width: 7
                height: 7
                radius: 3.5
                color: "transparent"
                border.color: Theme.isDark ? Theme.flowRingDark : Theme.accentAmber
                border.width: 1.2
                anchors.centerIn: parent
            }
        }

        MouseArea {
            anchors.fill: parent
            enabled: fieldRoot.interactive
            cursorShape: fieldRoot.interactive ? Qt.CrossCursor : Qt.ArrowCursor

            onClicked: function(mouse) {
                var nx = Math.max(0.0, Math.min(1.0, mouse.x / width))
                var ny = Math.max(0.0, Math.min(1.0, mouse.y / height))
                fieldRoot.pointSampled(nx, ny)
            }
            onPositionChanged: function(mouse) {
                if (pressed) {
                    var nx = Math.max(0.0, Math.min(1.0, mouse.x / width))
                    var ny = Math.max(0.0, Math.min(1.0, mouse.y / height))
                    fieldRoot.pointSampled(nx, ny)
                }
            }
        }
    }
}
