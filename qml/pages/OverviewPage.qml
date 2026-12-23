import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Effects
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
        spacing: Theme.sectionGap

        // Small, elegant one-line italic display greeting
        RowLayout {
            Layout.fillWidth: true
            Layout.rightMargin: 4
            spacing: 12

            Text {
                text: {
                    var hr = new Date().getHours()
                    var greet = hr < 12 ? "Good Morning" : (hr < 17 ? "Good Afternoon" : "Good Evening")
                    var uname = (typeof userProfile !== "undefined" && userProfile !== null && userProfile.displayName)
                        ? userProfile.displayName
                        : ((typeof currentUser !== "undefined" && currentUser !== null && String(currentUser).trim().length > 0)
                            ? String(currentUser).trim()
                            : "Operator")
                    return greet + ", " + uname
                }
                color: Theme.textPrimary
                font.family: Theme.fontDisplay
                font.pixelSize: Theme.isCompact ? 18 : 20
                font.weight: Font.Medium
                font.italic: true
                font.letterSpacing: 0.1
                maximumLineCount: 1
                elide: Text.ElideRight
                Layout.fillWidth: true
            }

            Text {
                text: AppState.equationText
                color: Theme.textMuted
                font.family: Theme.fontMono
                font.pixelSize: Theme.typeCaption
                elide: Text.ElideRight
                visible: overviewPage.availableWidth >= 820
            }
        }

        // Top Row: Project Summary + Model Info (stacks vertically on narrow half-screen snaps)
        GridLayout {
            id: topSummaryRow
            Layout.fillWidth: true
            columns: overviewPage.availableWidth < 760 ? 1 : 2
            columnSpacing: Theme.sectionGap
            rowSpacing: Theme.sectionGap

            // PROJECT SUMMARY CARD
            StatCard {
                id: projectSummaryCard
                Layout.fillWidth: true
                Layout.preferredWidth: topSummaryRow.columns === 1 ? -1 : 42
                Layout.minimumWidth: 0
                Layout.preferredHeight: Math.max(166, implicitHeight)
                title: "PROJECT SUMMARY"
                tooltipText: "High-level overview of the physics-informed surrogate verification workflow and benchmark target."

                bodyContent: ColumnLayout {
                    anchors.fill: parent
                    spacing: 10

                    // Hero heading: exact Text in dark mode; blue-to-violet gradient italic serif in light mode
                    Item {
                        Layout.fillWidth: true
                        implicitHeight: heroTextDark.implicitHeight

                        Text {
                            id: heroTextDark
                            anchors.left: parent.left
                            anchors.right: parent.right
                            text: "Physics-Informed\nSurrogate Verification"
                            color: Theme.textPrimary
                            font.family: Theme.fontDisplay
                            font.pixelSize: 21
                            font.weight: Theme.weightTitle
                            font.italic: true
                            lineHeight: 1.18
                            wrapMode: Text.WordWrap
                            visible: Theme.isDark
                        }

                        Item {
                            visible: !Theme.isDark
                            anchors.fill: parent

                            Text {
                                id: heroTextMask
                                anchors.left: parent.left
                                anchors.right: parent.right
                                text: "Physics-Informed\nSurrogate Verification"
                                color: Theme.onAccentText
                                font.family: Theme.fontDisplay
                                font.pixelSize: 23
                                font.weight: Theme.weightTitle
                                font.italic: true
                                lineHeight: 1.18
                                wrapMode: Text.WordWrap
                                layer.enabled: !Theme.isDark
                                visible: false
                            }

                            Rectangle {
                                id: heroGradRect
                                anchors.fill: parent
                                visible: false
                                gradient: Gradient {
                                    orientation: Gradient.Horizontal
                                    GradientStop { position: 0.0; color: Theme.heroGradStart }
                                    GradientStop { position: 1.0; color: Theme.heroGradEnd }
                                }
                            }

                            MultiEffect {
                                anchors.fill: parent
                                source: heroGradRect
                                maskEnabled: true
                                maskSource: heroTextMask
                                maskThresholdMin: 0.05
                                maskSpreadAtMin: 0.15
                            }
                        }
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
                Layout.fillHeight: true
                Layout.preferredWidth: topSummaryRow.columns === 1 ? -1 : 58
                Layout.minimumWidth: 0
                Layout.preferredHeight: Math.max(166, implicitHeight)
                title: "MODEL INFO"
                tooltipText: "Architecture, checkpoint, Reynolds number, optimizer schedule, and collocation budget."
                statusBadge: "VALIDATED"

                bodyContent: GridLayout {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    columns: overviewPage.availableWidth < 520 ? 2 : 3
                    columnSpacing: 12
                    rowSpacing: 10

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

        // Middle Row: 4 Metric Cards (2x2 on half-screen, 4-across on wide)
        GridLayout {
            id: metricsRow
            Layout.fillWidth: true
            columns: overviewPage.availableWidth < 460 ? 1 : (overviewPage.availableWidth < 780 ? 2 : 4)
            columnSpacing: Theme.sectionGap
            rowSpacing: Theme.sectionGap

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
                useLightGradient: true
                lightGradStart: Theme.metricBlueStart
                lightGradEnd: Theme.metricBlueEnd
            }

            AnimatedMetricCard {
                title: "RELATIVE L2 ERROR"
                targetText: AppState.relL2Value
                subtitle: "||u - u*||₂ / ||u*||₂"
                tooltipText: "Normalized L2 error comparing PINN velocity predictions u against benchmark reference u*."
                useLightGradient: true
                lightGradStart: Theme.metricPurpleStart
                lightGradEnd: Theme.metricPurpleEnd
            }

            AnimatedMetricCard {
                title: "PHYSICS RESIDUAL"
                targetText: AppState.residualValue
                subtitle: "Navier-Stokes PDE"
                tooltipText: "Mean squared residual of incompressible continuity and momentum Navier-Stokes equations."
                useLightGradient: true
                lightGradStart: Theme.metricCyanStart
                lightGradEnd: Theme.metricCyanEnd
            }

            AnimatedMetricCard {
                title: "BOUNDARY ERROR"
                targetText: AppState.boundaryValue
                subtitle: "Dirichlet & no-slip"
                tooltipText: "Root mean square boundary discrepancy across inlet, wall no-slip, and outlet conditions."
                useLightGradient: true
                lightGradStart: Theme.metricPinkStart
                lightGradEnd: Theme.metricPinkEnd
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
        Item {
            Layout.fillWidth: true
            implicitHeight: limCol.implicitHeight + Theme.cardPad * 2

            GlassPanel {
                anchors.fill: parent
                radius: Theme.isDark ? 18 : Theme.radiusCardScaled
            }

            ColumnLayout {
                id: limCol
                anchors.fill: parent
                anchors.margins: Theme.cardPad
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    // Warning triangle icon
                    Canvas {
                        id: warnTriCanvas
                        width: 15
                        height: 15
                        Connections {
                            target: Theme
                            function onIsDarkChanged() { warnTriCanvas.requestPaint() }
                        }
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

                GridLayout {
                    Layout.fillWidth: true
                    columns: overviewPage.availableWidth < 760 ? 1 : 3
                    columnSpacing: 20
                    rowSpacing: 10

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

    // Floating Welcome Toast (top right, appears once per login)
    WelcomeToast {
        id: welcomeToast
        parent: overviewPage
        z: 120
        x: Math.max(8, overviewPage.width - width - 8)
        y: 8
    }

    // Floating AERO Companion Mascot + "Ask AERO" Button (bottom right)
    AeroCompanion {
        id: aeroCompanion
        parent: overviewPage
        z: 110
        compact: overviewPage.width < 1180 || overviewPage.height < 640
        x: Math.max(8, overviewPage.width - width - (compact ? 6 : 12))
        y: Math.max(8, overviewPage.height - height - (compact ? 4 : 8))
    }
}
