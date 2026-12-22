import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import ".."
import "../components"

ScrollView {
    id: overviewPage
    contentWidth: availableWidth
    clip: true

    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

    ColumnLayout {
        width: overviewPage.availableWidth
        spacing: 16

        // Top Row: Project Summary + Model Info
        RowLayout {
            id: topSummaryRow
            Layout.fillWidth: true
            Layout.preferredHeight: Math.max(248, projectSummaryCard.implicitHeight, modelInfoCard.implicitHeight)
            spacing: 16

            // PROJECT SUMMARY CARD
            StatCard {
                id: projectSummaryCard
                Layout.fillWidth: true
                Layout.preferredWidth: 42
                Layout.minimumWidth: 260
                Layout.fillHeight: true
                title: "PROJECT SUMMARY"
                tooltipText: "High-level overview of the physics-informed surrogate verification workflow and benchmark target."

                bodyContent: ColumnLayout {
                    anchors.fill: parent
                    spacing: 10

                    Text {
                        Layout.fillWidth: true
                        text: "Physics-Informed\nSurrogate Verification"
                        color: Theme.textPrimary
                        font.family: Theme.fontSans
                        font.pixelSize: 19
                        font.weight: Font.Bold
                        lineHeight: 1.18
                        wrapMode: Text.WordWrap
                    }

                    Text {
                        Layout.fillWidth: true
                        text: "AeroTwin evaluates how accurately a Physics-Informed Neural Network predicts velocity and pressure fields against exact analytical and high-order CFD benchmarks. Researchers inspect pointwise error, PDE residual convergence, and boundary fidelity across canonical flow regimes."
                        color: Theme.textSecondary
                        font.family: Theme.fontSans
                        font.pixelSize: 12
                        lineHeight: 1.38
                        wrapMode: Text.WordWrap
                    }

                    Item { Layout.fillHeight: true; Layout.minimumHeight: 4 }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        Text {
                            text: "ACTIVE BENCHMARK"
                            color: Theme.textMuted
                            font.family: Theme.fontSans
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                            font.letterSpacing: 0.6
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignRight
                            text: AppState.benchmarkName
                            color: Theme.isDark ? Theme.accentCyan : Theme.accentPurple
                            font.family: Theme.fontSans
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }
                    }
                }
            }

            // MODEL INFO CARD
            StatCard {
                id: modelInfoCard
                Layout.fillWidth: true
                Layout.preferredWidth: 58
                Layout.minimumWidth: 320
                Layout.fillHeight: true
                title: "MODEL INFO"
                tooltipText: "Architecture, checkpoint, Reynolds number, optimizer schedule, and collocation budget."
                statusBadge: "VALIDATED"

                bodyContent: GridLayout {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    columns: 3
                    columnSpacing: 16
                    rowSpacing: 16

                    // Cell 1: GEOMETRY
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        Text {
                            text: "GEOMETRY"
                            color: Theme.textMuted
                            font.family: Theme.fontSans
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                            font.letterSpacing: 0.6
                        }
                        Text {
                            Layout.fillWidth: true
                            text: AppState.geometryText
                            color: Theme.textPrimary
                            font.family: Theme.fontMono
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            wrapMode: Text.WordWrap
                        }
                    }

                    // Cell 2: REYNOLDS NUMBER
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        Text {
                            text: "REYNOLDS NUMBER (RE)"
                            color: Theme.textMuted
                            font.family: Theme.fontSans
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                            font.letterSpacing: 0.6
                        }
                        Text {
                            Layout.fillWidth: true
                            text: AppState.reynoldsText
                            color: Theme.accentAmber
                            font.family: Theme.fontMono
                            font.pixelSize: 13
                            font.weight: Font.Bold
                        }
                    }

                    // Cell 3: CHECKPOINT FILE
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        Text {
                            text: "CHECKPOINT FILE"
                            color: Theme.textMuted
                            font.family: Theme.fontSans
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                            font.letterSpacing: 0.6
                        }
                        Text {
                            Layout.fillWidth: true
                            text: AppState.checkpointText
                            color: Theme.accentCyan
                            font.family: Theme.fontMono
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            elide: Text.ElideMiddle
                        }
                    }

                    // Cell 4: NETWORK SIZE
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        Text {
                            text: "NETWORK SIZE"
                            color: Theme.textMuted
                            font.family: Theme.fontSans
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                            font.letterSpacing: 0.6
                        }
                        Text {
                            Layout.fillWidth: true
                            text: AppState.networkSizeText
                            color: Theme.textPrimary
                            font.family: Theme.fontMono
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            wrapMode: Text.WordWrap
                        }
                    }

                    // Cell 5: TRAINED EPOCHS
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        Text {
                            text: "TRAINED EPOCHS"
                            color: Theme.textMuted
                            font.family: Theme.fontSans
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                            font.letterSpacing: 0.6
                        }
                        Text {
                            Layout.fillWidth: true
                            text: AppState.epochsText
                            color: Theme.textPrimary
                            font.family: Theme.fontMono
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            wrapMode: Text.WordWrap
                        }
                    }

                    // Cell 6: COLLOCATION POINTS
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        Text {
                            text: "COLLOCATION POINTS"
                            color: Theme.textMuted
                            font.family: Theme.fontSans
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                            font.letterSpacing: 0.6
                        }
                        Text {
                            Layout.fillWidth: true
                            text: AppState.collocationText
                            color: Theme.textPrimary
                            font.family: Theme.fontMono
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            wrapMode: Text.WordWrap
                        }
                    }
                }
            }
        }

        // Middle Row: 4 Metric Cards with Tooltips
        RowLayout {
            id: metricsRow
            Layout.fillWidth: true
            spacing: 14

            // Subtle count-up/reveal helper for KPI cards when case changes
            component AnimatedMetricCard: MetricCard {
                id: amc
                property string targetText: ""
                property real _progress: 1.0
                value: {
                    if (Theme.reduceMotion || _progress >= 0.999) return targetText
                    var m = targetText.match(/^(-?\d+(?:\.\d+)?)(.*)$/)
                    if (!m) return targetText
                    var num = parseFloat(m[1])
                    var dec = (m[1].indexOf(".") !== -1) ? m[1].split(".")[1].length : 0
                    return (num * _progress).toFixed(dec) + m[2]
                }
                onTargetTextChanged: {
                    if (!Theme.reduceMotion) _countAnim.restart()
                    else _progress = 1.0
                }
                NumberAnimation {
                    id: _countAnim
                    target: amc
                    property: "_progress"
                    from: 0.0
                    to: 1.0
                    duration: Theme.durationSlow
                    easing.type: Theme.easingOut
                }
            }

            AnimatedMetricCard {
                title: "RMSE"
                targetText: AppState.rmseValue
                subtitle: "Pointwise u, v, p field"
                tooltipText: "Root mean square error across predicted (u, v, p) fields."
            }

            AnimatedMetricCard {
                title: "RELATIVE L2 ERROR"
                targetText: AppState.relL2Value
                subtitle: "||u - u*||₂ / ||u*||₂"
                tooltipText: "Normalized L2 error comparing PINN velocity predictions u against benchmark reference u*."
            }

            AnimatedMetricCard {
                title: "PHYSICS RESIDUAL"
                targetText: AppState.residualValue
                subtitle: "Navier-Stokes PDE"
                tooltipText: "Mean squared residual of incompressible continuity and momentum Navier-Stokes equations."
            }

            AnimatedMetricCard {
                title: "BOUNDARY ERROR"
                targetText: AppState.boundaryValue
                subtitle: "Dirichlet & no-slip"
                tooltipText: "Root mean square boundary discrepancy across inlet, wall no-slip, and outlet conditions."
            }
        }

        Item {
            Layout.fillWidth: true
            implicitHeight: liveStrip.implicitHeight

            TempStrip {
                id: liveStrip
                anchors.left: parent.left
                anchors.right: parent.right
            }

            // Pulsing live dot next to the LIVE BLADE TEMPERATURES heading
            Row {
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.topMargin: 1
                spacing: 6

                Rectangle {
                    width: 8
                    height: 8
                    radius: 4
                    color: Theme.statusGreen
                    anchors.verticalCenter: parent.verticalCenter
                    opacity: Theme.reduceMotion ? 1.0 : 0.9

                    SequentialAnimation on opacity {
                        running: !Theme.reduceMotion && overviewPage.visible
                        loops: Animation.Infinite
                        NumberAnimation { to: 0.3; duration: 750; easing.type: Theme.easingOut }
                        NumberAnimation { to: 1.0; duration: 750; easing.type: Theme.easingOut }
                    }
                }

                Text {
                    text: "LIVE"
                    color: Theme.statusGreen
                    font.family: Theme.fontSans
                    font.pixelSize: Theme.typeCaption
                    font.weight: Font.Bold
                    font.letterSpacing: 1.1
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
        }

        // Bottom Row: Limitations Card
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: limCol.implicitHeight + 36
            color: Theme.cardBg
            radius: 12
            border.width: 1
            border.color: Theme.cardBorder

            ColumnLayout {
                id: limCol
                anchors.fill: parent
                anchors.margins: 18
                spacing: 14

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    // Warning triangle icon
                    Canvas {
                        width: 15
                        height: 15
                        onPaint: {
                            var ctx = getContext("2d")
                            ctx.reset()
                            ctx.strokeStyle = Theme.accentAmber
                            ctx.lineWidth = 1.4
                            ctx.lineJoin = "round"
                            ctx.beginPath()
                            ctx.moveTo(7.5, 2)
                            ctx.lineTo(13.5, 13)
                            ctx.lineTo(1.5, 13)
                            ctx.closePath()
                            ctx.stroke()
                            ctx.fillStyle = Theme.accentAmber
                            ctx.fillRect(7, 6, 1.1, 3.8)
                            ctx.fillRect(7, 10.8, 1.1, 1.1)
                        }
                    }

                    Text {
                        text: "LIMITATIONS"
                        color: Theme.textMuted
                        font.family: Theme.fontSans
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.7
                    }

                    Item { Layout.fillWidth: true }

                    InfoBadge {
                        tooltipText: "Known regime boundaries, physical modeling assumptions, and domain validity limits."
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 20

                    Repeater {
                        model: [
                            AppState.isCylinder
                                ? "Validated strictly for 2D laminar vortex shedding at Re = 100; turbulent wakes require LES/RANS closure."
                                : "Validated strictly for steady laminar flow at Re = 40; higher Reynolds regimes require retraining.",
                            "Assumes 2D incompressible Newtonian fluid without turbulence closure or 3D spanwise effects.",
                            "Extrapolation outside the collocation domain exhibits elevated divergence residuals (> 1e-03)."
                        ]

                        delegate: RowLayout {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignTop
                            spacing: 8

                            Rectangle {
                                width: 5
                                height: 5
                                radius: 2.5
                                color: Theme.accentAmber
                                Layout.alignment: Qt.AlignTop
                                Layout.topMargin: 6
                            }

                            Text {
                                Layout.fillWidth: true
                                text: modelData
                                color: Theme.textSecondary
                                font.family: Theme.fontSans
                                font.pixelSize: 12
                                lineHeight: 1.4
                                wrapMode: Text.WordWrap
                            }
                        }
                    }
                }
            }
        }
    }
}
