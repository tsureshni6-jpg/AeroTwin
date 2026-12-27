import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ".."
import "../components"

ScrollView {
    id: trainingScroll
    contentWidth: availableWidth
    bottomPadding: 24
    clip: true
    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
    ScrollBar.vertical: ScrollBar {
        id: trainVBar
        policy: ScrollBar.AsNeeded
        implicitWidth: 6
        padding: 0
        background: Item {}
        contentItem: Rectangle {
            radius: 3
            color: trainVBar.pressed ? Theme.accentPrimary
                 : (trainVBar.hovered ? Theme.textMuted
                 : (Theme.isDark ? Qt.rgba(1, 1, 1, 0.25) : Qt.rgba(20 / 255.0, 35 / 255.0, 63 / 255.0, 0.22)))
            opacity: (trainVBar.active || trainVBar.hovered || trainVBar.pressed) ? 0.95 : 0.45
            Behavior on opacity { NumberAnimation { duration: Theme.durationFast } }
        }
    }

ColumnLayout {
    id: trainingPage
    width: trainingScroll.availableWidth
    height: Math.max(implicitHeight, trainingScroll.availableHeight)
    spacing: 14

    readonly property var mi: (typeof modelInfo !== "undefined" && modelInfo) ? modelInfo : ({})
    readonly property var miPushed: (mi && mi.pushed_checkpoint) ? mi.pushed_checkpoint : ({})
    readonly property var miExtra: (mi && mi.extra_run) ? mi.extra_run : ({})
    readonly property string archLabel: (mi.architecture ? String(mi.architecture) : "3-32-32-1")
                                      + " " + (mi.activation ? String(mi.activation) : "Tanh")
    readonly property real pushedMse: miPushed.test_mse !== undefined ? Number(miPushed.test_mse) : 171.437
    readonly property real pushedRmse: miPushed.test_rmse !== undefined ? Number(miPushed.test_rmse) : 13.093
    readonly property real pushedL2: miPushed.relative_l2 !== undefined ? Number(miPushed.relative_l2) : 0.5023
    readonly property int extraEpochs: miExtra.epochs !== undefined ? Number(miExtra.epochs) : 300
    readonly property real extraLoss: miExtra.final_train_loss !== undefined ? Number(miExtra.final_train_loss) : 167.212
    readonly property real extraRmse: miExtra.test_rmse !== undefined ? Number(miExtra.test_rmse) : 12.979
    readonly property real extraL2: miExtra.relative_l2 !== undefined ? Number(miExtra.relative_l2) : 0.4979
    readonly property string optSummary: (mi.optimizer ? String(mi.optimizer) : "Adam")
                                       + " · lr " + (mi.learning_rate !== undefined ? String(mi.learning_rate) : "0.001")

    property int hoverEpochIdx: 4
    property var runs: [
        {
            name: miPushed.name ? String(miPushed.name) : "aerotwin_pinn_2d.pth",
            best: false,
            arch: archLabel,
            epochs: "N/A",
            l2: pushedL2,
            l2Str: pushedL2.toFixed(4),
            rmse: pushedRmse,
            rmseStr: pushedRmse.toFixed(3),
            mse: pushedMse,
            lossOrMse: pushedMse,
            date: "Pushed",
            color: "#EAB308"
        },
        {
            name: miExtra.name ? String(miExtra.name) : "extra_run_300ep (experiment)",
            best: false,
            arch: archLabel,
            epochs: String(extraEpochs),
            l2: extraL2,
            l2Str: extraL2.toFixed(4),
            rmse: extraRmse,
            rmseStr: extraRmse.toFixed(3),
            mse: extraLoss,
            lossOrMse: extraLoss,
            date: "Experiment",
            color: "#38BDF8"
        }
    ]

    property var selectedFlags: [true, true]

    readonly property var selectedRuns: {
        var list = []
        for (var i = 0; i < runs.length; i++) {
            if (selectedFlags[i]) list.push(runs[i])
        }
        return list
    }

    function toggleRun(idx) {
        var next = selectedFlags.slice()
        // Keep at least 1 selected
        var count = 0
        for (var i = 0; i < next.length; i++) if (next[i]) count++
        if (next[idx] && count <= 1) return
        next[idx] = !next[idx]
        selectedFlags = next
    }

    // Top Row: Training Loss Chart + Model Runs Table
    GridLayout {
        id: trainingTopGrid
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        Layout.fillHeight: trainingScroll.availableWidth >= 900
        Layout.preferredHeight: trainingScroll.availableWidth >= 900 ? 62 : -1
        Layout.minimumHeight: 210
        columns: trainingScroll.availableWidth < 900 ? 1 : 2
        columnSpacing: Theme.sectionGap
        rowSpacing: Theme.sectionGap

        // Left: Training Loss (Log Scale)
        StatCard {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.preferredWidth: trainingTopGrid.columns === 1 ? -1 : 46
            Layout.fillHeight: trainingTopGrid.columns === 2
            Layout.minimumHeight: 240
            title: "TRAINING LOSS (SAMPLE CURVE)"
            tooltipText: "Per-epoch curve is illustrative Sample data. Real extra experiment run (300 epochs) reported final training loss " + trainingPage.extraLoss.toFixed(3) + "."
            rightLabel: trainingPage.optSummary + " · Sample"

            bodyContent: ColumnLayout {
                anchors.fill: parent
                spacing: 8

                // Legend
                Flow {
                    Layout.fillWidth: true
                    spacing: 12
                    Repeater {
                        model: [
                            { label: "— TOTAL", color: Theme.accentPurple },
                            { label: "— PDE", color: Theme.accentCyan },
                            { label: "— BOUNDARY", color: Theme.accentAmber },
                            { label: "— DATA", color: Theme.accentPink }
                        ]
                        delegate: Text {
                            text: modelData.label
                            color: modelData.color
                            font.family: Theme.fontMono
                            font.pixelSize: 10
                            font.weight: Font.Bold
                        }
                    }
                }

                // Log-scale Convergence Plot Canvas
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    readonly property var lossSamples: [
                        { epoch: "0 (Sample)",   tot: "Sample", pde: "Sample", bc: "Sample", dat: "Sample" },
                        { epoch: "75 (Sample)",  tot: "Sample", pde: "Sample", bc: "Sample", dat: "Sample" },
                        { epoch: "150 (Sample)", tot: "Sample", pde: "Sample", bc: "Sample", dat: "Sample" },
                        { epoch: "225 (Sample)", tot: "Sample", pde: "Sample", bc: "Sample", dat: "Sample" },
                        { epoch: String(trainingPage.extraEpochs) + " (Exp.)", tot: trainingPage.extraLoss.toFixed(3), pde: "N/A", bc: "N/A", dat: "N/A" }
                    ]

                    Canvas {
                        id: lossCanvas
                        anchors.fill: parent

                        onWidthChanged: requestPaint()
                        onHeightChanged: requestPaint()
                        Connections {
                            target: Theme
                            function onIsDarkChanged() { lossCanvas.requestPaint() }
                        }

                        onPaint: {
                            var ctx = getContext("2d")
                            var w = width
                            var h = height
                            if (w < 40 || h < 40) return
                            ctx.clearRect(0, 0, w, h)

                            var padL = 36
                            var padR = 14
                            var padT = 12
                            var padB = 24
                            var pw = w - padL - padR
                            var ph = h - padT - padB

                            // Grid lines & Y labels (1e0, 1e-2, 1e-4, 1e-6)
                            var yLabels = ["1e0", "1e-2", "1e-4", "1e-6"]
                            ctx.font = "10px 'Cascadia Mono'"
                            ctx.textAlign = "right"
                            ctx.textBaseline = "middle"

                            for (var i = 0; i < 4; i++) {
                                var yy = padT + (i / 3.0) * ph
                                ctx.strokeStyle = Theme.isDark ? "rgba(148,163,184,0.12)" : Theme.chartGridLight
                                ctx.lineWidth = 1
                                ctx.beginPath()
                                ctx.moveTo(padL, yy)
                                ctx.lineTo(w - padR, yy)
                                ctx.stroke()

                                ctx.fillStyle = Theme.textMuted
                                ctx.fillText(yLabels[i], padL - 6, yy)
                            }

                            // X labels
                            var xLabels = ["0", String(Math.round(trainingPage.extraEpochs / 2)), String(trainingPage.extraEpochs)]
                            ctx.textAlign = "center"
                            ctx.textBaseline = "top"
                            for (var xi = 0; xi < 3; xi++) {
                                var xx = padL + (xi / 2.0) * pw
                                ctx.fillStyle = Theme.textMuted
                                ctx.fillText(xLabels[xi], xx, h - padB + 6)
                            }

                            // 4 convergence curves (normalized log10 y from 0 to -6)
                            function drawCurve(pts, col) {
                                ctx.strokeStyle = col
                                ctx.lineWidth = 2.0
                                ctx.beginPath()
                                for (var k = 0; k < pts.length; k++) {
                                    var px = padL + pts[k][0] * pw
                                    var py = padT + (pts[k][1] / 6.0) * ph
                                    if (k === 0) ctx.moveTo(px, py)
                                    else ctx.lineTo(px, py)
                                }
                                ctx.stroke()
                            }

                            drawCurve([[0.0, 0.7], [0.25, 1.55], [0.5, 2.5], [0.77, 3.25], [1.0, 4.65]], Theme.accentPurple)
                            drawCurve([[0.0, 0.95], [0.25, 1.80], [0.5, 2.75], [0.77, 3.45], [1.0, 4.82]], Theme.accentCyan)
                            drawCurve([[0.0, 1.25], [0.25, 2.25], [0.5, 3.20], [0.77, 3.95], [1.0, 5.42]], Theme.accentAmber)
                            drawCurve([[0.0, 1.50], [0.25, 2.55], [0.5, 3.55], [0.77, 4.35], [1.0, 5.82]], Theme.accentPink)
                        }
                    }

                    // Hover readout tooltip card inside chart
                    Rectangle {
                        id: epochBox
                        width: Math.min(210, Math.max(150, parent.width - 20))
                        height: 68
                        radius: 8
                        anchors.right: parent.right
                        anchors.rightMargin: 16
                        anchors.top: parent.top
                        anchors.topMargin: 6
                        color: Theme.isDark ? "#EB141A3B" : Theme.chartTooltipLight
                        border.width: 1
                        border.color: Theme.cardBorderHover

                        property var cur: parent.lossSamples[trainingPage.hoverEpochIdx]

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 9
                            spacing: 4

                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    text: "EPOCH"
                                    color: Theme.textMuted
                                    font.family: Theme.fontSans
                                    font.pixelSize: 10
                                    font.weight: Font.Bold
                                }
                                Item { Layout.fillWidth: true }
                                Text {
                                    text: epochBox.cur.epoch
                                    color: Theme.textPrimary
                                    font.family: Theme.fontMono
                                    font.pixelSize: 11
                                    font.weight: Font.Bold
                                }
                            }

                            GridLayout {
                                Layout.fillWidth: true
                                columns: 2
                                columnSpacing: 10
                                rowSpacing: 2

                                Text { text: "Tot: " + epochBox.cur.tot; color: Theme.textPrimary; font.family: Theme.fontMono; font.pixelSize: 10; font.weight: Font.Bold }
                                Text { text: "PDE: " + epochBox.cur.pde; color: Theme.accentCyan; font.family: Theme.fontMono; font.pixelSize: 10; font.weight: Font.Bold }
                                Text { text: "BC:  " + epochBox.cur.bc;  color: Theme.accentAmber; font.family: Theme.fontMono; font.pixelSize: 10; font.weight: Font.Bold }
                                Text { text: "Dat: " + epochBox.cur.dat; color: Theme.accentPink; font.family: Theme.fontMono; font.pixelSize: 10; font.weight: Font.Bold }
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onPositionChanged: function(mouse) {
                            var frac = Math.max(0.0, Math.min(0.999, (mouse.x - 36) / Math.max(1, width - 50)))
                            trainingPage.hoverEpochIdx = Math.floor(frac * 5)
                        }
                        onExited: trainingPage.hoverEpochIdx = 4
                    }
                }
            }
        }

        // Right: Model Runs Table
        StatCard {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.preferredWidth: trainingTopGrid.columns === 1 ? -1 : 54
            Layout.fillHeight: trainingTopGrid.columns === 2
            Layout.minimumHeight: 220
            title: "MODEL RUNS"
            tooltipText: "Select one or more training runs to compare error and residual metrics below."

            headerExtra: Rectangle {
                implicitWidth: cmpRow.implicitWidth + 20
                height: 26
                radius: 8
                color: cmpMouse.containsMouse ? Theme.accentPurpleHover : Theme.accentPurple

                Row {
                    id: cmpRow
                    anchors.centerIn: parent
                    spacing: 5
                    Text { text: "✦"; color: "#FFFFFF"; font.pixelSize: 10 }
                    Text {
                        text: "Compare"
                        color: "#FFFFFF"
                        font.family: Theme.fontSans
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                }

                MouseArea {
                    id: cmpMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        // Toggle between showing both runs or only the pushed checkpoint
                        if (trainingPage.selectedFlags[1]) {
                            trainingPage.selectedFlags = [true, false]
                        } else {
                            trainingPage.selectedFlags = [true, true]
                        }
                    }
                }
            }

            bodyContent: ColumnLayout {
                anchors.fill: parent
                spacing: 6

                // Column Header
                RowLayout {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    Layout.leftMargin: 32
                    Layout.rightMargin: 8
                    spacing: 6

                    Text { Layout.fillWidth: true; Layout.minimumWidth: 0; Layout.preferredWidth: 2.2; elide: Text.ElideRight; text: "RUN NAME"; color: Theme.textMuted; font.family: Theme.fontSans; font.pixelSize: 10; font.weight: Font.Bold }
                    Text { Layout.fillWidth: true; Layout.minimumWidth: 0; Layout.preferredWidth: 1.4; elide: Text.ElideRight; text: "ARCH";     color: Theme.textMuted; font.family: Theme.fontSans; font.pixelSize: 10; font.weight: Font.Bold }
                    Text { Layout.fillWidth: true; Layout.minimumWidth: 0; Layout.preferredWidth: 1.1; elide: Text.ElideRight; text: "EPOCHS";   color: Theme.textMuted; font.family: Theme.fontSans; font.pixelSize: 10; font.weight: Font.Bold }
                    Text { Layout.fillWidth: true; Layout.minimumWidth: 0; Layout.preferredWidth: 1.1; elide: Text.ElideRight; text: "L2";       color: Theme.textMuted; font.family: Theme.fontSans; font.pixelSize: 10; font.weight: Font.Bold }
                    Text { Layout.fillWidth: true; Layout.minimumWidth: 0; Layout.preferredWidth: 1.1; elide: Text.ElideRight; text: "RMSE";     color: Theme.textMuted; font.family: Theme.fontSans; font.pixelSize: 10; font.weight: Font.Bold }
                    Text { Layout.fillWidth: true; Layout.minimumWidth: 0; Layout.preferredWidth: 1.3; elide: Text.ElideRight; text: "TYPE";     color: Theme.textMuted; font.family: Theme.fontSans; font.pixelSize: 10; font.weight: Font.Bold; horizontalAlignment: Text.AlignRight }
                }

                Repeater {
                    model: trainingPage.runs
                    delegate: Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 38
                        radius: 8
                        property bool checked: trainingPage.selectedFlags[index]
                        color: index === 0
                            ? (Theme.isDark ? Theme.trainSelDark : Theme.trainSelLight)
                            : (rowMouse.containsMouse ? Theme.cardBgInner : "transparent")
                        border.width: index === 0 ? 1 : 0
                        border.color: index === 0 ? Theme.cardBorderHover : "transparent"

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            spacing: 8

                            // Check circle
                            Rectangle {
                                width: 16
                                height: 16
                                radius: 8
                                color: checked ? Theme.accentPurple : "transparent"
                                border.width: 1.3
                                border.color: checked ? Theme.accentPurple : Theme.textMuted

                                Text {
                                    visible: checked
                                    anchors.centerIn: parent
                                    text: "✓"
                                    color: "#FFFFFF"
                                    font.pixelSize: 10
                                    font.weight: Font.Bold
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                Layout.preferredWidth: 2.2
                                spacing: 4
                                Text {
                                    Layout.fillWidth: true
                                    Layout.minimumWidth: 0
                                    text: modelData.name
                                    color: Theme.textPrimary
                                    font.family: Theme.fontMono
                                    font.pixelSize: 11
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }
                                Rectangle {
                                    visible: modelData.best
                                    width: 32
                                    height: 16
                                    radius: 8
                                    color: Theme.accentAmberSoft
                                    border.width: 1
                                    border.color: Theme.accentAmber
                                    Text {
                                        anchors.centerIn: parent
                                        text: "BEST"
                                        color: Theme.accentAmber
                                        font.family: Theme.fontSans
                                        font.pixelSize: 9
                                        font.weight: Font.Bold
                                    }
                                }
                            }

                            Text { Layout.fillWidth: true; Layout.minimumWidth: 0; Layout.preferredWidth: 1.4; elide: Text.ElideRight; text: modelData.arch;   color: Theme.textSecondary; font.family: Theme.fontMono; font.pixelSize: 11 }
                            Text { Layout.fillWidth: true; Layout.minimumWidth: 0; Layout.preferredWidth: 1.1; elide: Text.ElideRight; text: modelData.epochs; color: Theme.textPrimary;   font.family: Theme.fontMono; font.pixelSize: 11; font.weight: Font.DemiBold }
                            Text { Layout.fillWidth: true; Layout.minimumWidth: 0; Layout.preferredWidth: 1.1; elide: Text.ElideRight; text: modelData.l2Str;  color: index === 0 ? Theme.accentAmber : Theme.textPrimary; font.family: Theme.fontMono; font.pixelSize: 11; font.weight: Font.Bold }
                            Text { Layout.fillWidth: true; Layout.minimumWidth: 0; Layout.preferredWidth: 1.1; elide: Text.ElideRight; text: modelData.rmseStr;color: Theme.textPrimary;   font.family: Theme.fontMono; font.pixelSize: 11; font.weight: Font.Medium }
                            Text { Layout.fillWidth: true; Layout.minimumWidth: 0; Layout.preferredWidth: 1.3; elide: Text.ElideRight; text: modelData.date;   color: Theme.textMuted;     font.family: Theme.fontMono; font.pixelSize: 10; horizontalAlignment: Text.AlignRight }
                        }

                        MouseArea {
                            id: rowMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: trainingPage.toggleRun(index)
                        }
                    }
                }

                Item { Layout.fillHeight: true }
            }
        }
    }

    // Selected Runs Legend Strip
    Item {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        implicitHeight: legendFlow.implicitHeight + 18

        GlassPanel {
            anchors.fill: parent
            radius: 18
            showShadow: false
        }

        Flow {
            id: legendFlow
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 16
            anchors.rightMargin: 16
            spacing: 16

            Repeater {
                model: trainingPage.selectedRuns
                delegate: Row {
                    spacing: 7
                    Rectangle {
                        width: 8
                        height: 8
                        radius: 4
                        color: modelData.color
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text {
                        text: modelData.name
                        color: Theme.textPrimary
                        font.family: Theme.fontMono
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                    }
                }
            }
        }
    }

    // Bottom Row: 4 Metric Comparison Bar Charts (2x2 when narrow, 1 col when very narrow)
    GridLayout {
        id: trainingBottomGrid
        readonly property int rowCount: Math.ceil(4 / columns)
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        Layout.fillHeight: trainingScroll.availableWidth >= 900
        Layout.preferredHeight: trainingScroll.availableWidth >= 900 ? 38 : -1
        Layout.minimumHeight: rowCount * 170 + (rowCount - 1) * Theme.sectionGap
        columns: trainingScroll.availableWidth < 500 ? 1 : (trainingScroll.availableWidth < 900 ? 2 : 4)
        columnSpacing: Theme.sectionGap
        rowSpacing: Theme.sectionGap

        Repeater {
            model: [
                { title: "RELATIVE L2",          key: "l2",        suffix: "", dec: 4, maxVal: 0.65 },
                { title: "TEST RMSE",            key: "rmse",      suffix: "", dec: 3, maxVal: 16.0 },
                { title: "TEST MSE / EXP. LOSS", key: "lossOrMse", suffix: "", dec: 3, maxVal: 200.0 },
                { title: "TEST MSE (PUSHED)",    key: "mse",       suffix: "", dec: 3, maxVal: 200.0 }
            ]

            delegate: Item {
                id: barCard
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                Layout.fillHeight: true
                Layout.minimumHeight: 170
                implicitHeight: 170
                clip: true

                property var metricSpec: modelData

                GlassPanel {
                    anchors.fill: parent
                    radius: 20
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 8

                    Text {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        elide: Text.ElideRight
                        text: barCard.metricSpec.title
                        color: Theme.textMuted
                        font.family: Theme.fontSans
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.5
                    }

                    RowLayout {
                        id: barsRow
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.minimumWidth: 0
                        spacing: Math.max(4, Math.min(12, Math.floor(barCard.width / 26)))

                        Repeater {
                            model: trainingPage.selectedRuns
                            delegate: ColumnLayout {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                Layout.minimumWidth: 0
                                spacing: 4

                                Item { Layout.fillHeight: true }

                                Text {
                                    Layout.fillWidth: true
                                    Layout.minimumWidth: 0
                                    horizontalAlignment: Text.AlignHCenter
                                    elide: Text.ElideRight
                                    text: Number(modelData[barCard.metricSpec.key]).toFixed(barCard.metricSpec.dec !== undefined ? barCard.metricSpec.dec : 2) + barCard.metricSpec.suffix
                                    color: Theme.textPrimary
                                    font.family: Theme.fontMono
                                    font.pixelSize: 10
                                    font.weight: Font.Bold
                                }

                                Rectangle {
                                    Layout.alignment: Qt.AlignHCenter
                                    property real maxBarH: Math.max(16, Math.min(92, barsRow.height - 22))
                                    Layout.preferredWidth: Math.max(10, Math.min(28, parent.width - 4))
                                    Layout.preferredHeight: Math.max(
                                        10,
                                        Math.min(maxBarH, (modelData[barCard.metricSpec.key] / barCard.metricSpec.maxVal) * maxBarH)
                                    )
                                    radius: 4
                                    color: modelData.color
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
}
