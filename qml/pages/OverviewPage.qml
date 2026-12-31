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

    readonly property var mi: (typeof modelInfo !== "undefined" && modelInfo && modelInfo.data) ? modelInfo.data : ({})
    readonly property var miPushed: (mi && mi.pushed_checkpoint) ? mi.pushed_checkpoint : ({})
    readonly property string modelName: mi.model_name ? String(mi.model_name) : "2D transient heat PINN"
    readonly property string archText: mi.architecture ? String(mi.architecture) : "Not available"
    readonly property string inputsText: mi.inputs ? String(mi.inputs) : "Not available"
    readonly property string checkpointFile: mi.checkpoint_file ? String(mi.checkpoint_file) : "Not available"
    readonly property string statusBadgeText: mi.status ? String(mi.status) : "NOT VALIDATED"
    readonly property string statusNote: mi.status_note ? String(mi.status_note) : ""
    readonly property string unitText: mi.temperature_unit ? String(mi.temperature_unit) : "Not confirmed"
    readonly property string optimizerText: mi.optimizer ? String(mi.optimizer) : "Not available"
    readonly property string collocationText: mi.collocation_points ? String(mi.collocation_points) : "Not available"
    readonly property string tempRangeText: (mi.dataset_temperature_range ? String(mi.dataset_temperature_range) : "Not available")
                                          + " " + unitText
    readonly property string pushedRmseText: (miPushed.test_rmse !== undefined && miPushed.test_rmse !== null)
                                           ? Number(miPushed.test_rmse).toFixed(3) : "Not available"
    readonly property string pushedRelL2Text: (miPushed.relative_l2 !== undefined && miPushed.relative_l2 !== null)
                                            ? Number(miPushed.relative_l2).toFixed(4) : "Not available"
    readonly property string physicsResidualText: mi.physics_residual ? String(mi.physics_residual) : "Not available"
    readonly property string boundaryErrorText: mi.boundary_error ? String(mi.boundary_error) : "Not available"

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
                text: overviewPage.modelName + " · " + overviewPage.archText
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

                    // Hero heading: exact Text in dark mode; reliable GradientText in light mode
                    Item {
                        Layout.fillWidth: true
                        implicitHeight: Theme.isDark ? heroTextDark.implicitHeight : heroTextLight.implicitHeight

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

                        GradientText {
                            id: heroTextLight
                            visible: !Theme.isDark
                            anchors.left: parent.left
                            anchors.right: parent.right
                            text: "Physics-Informed\nSurrogate Verification"
                            startColor: Theme.heroGradStart
                            endColor: Theme.heroGradEnd
                            fontFamily: Theme.fontDisplay
                            fontPixelSize: 23
                            fontWeight: Theme.weightTitle
                            fontItalic: true
                            lineHeight: 1.18
                            wrapMode: Text.WordWrap
                            elide: Text.ElideNone
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: "AeroTwin monitors the active " + overviewPage.modelName + " surrogate checkpoint (" + overviewPage.checkpointFile + "). Metrics shown below reflect the pushed checkpoint test evaluation; temperature unit: " + overviewPage.unitText + "."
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
                            text: "ACTIVE MODEL"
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
                            text: overviewPage.modelName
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
                tooltipText: overviewPage.statusNote.length > 0
                    ? overviewPage.statusNote
                    : "Architecture, checkpoint, inputs, dataset temperature range, optimizer, and collocation budget."
                statusBadge: overviewPage.statusBadgeText
                statusBadgeTone: "warning"
                statusBadgeTooltip: overviewPage.statusNote

                bodyContent: GridLayout {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    columns: overviewPage.availableWidth < 520 ? 2 : 3
                    columnSpacing: 12
                    rowSpacing: 10

                    // Cell 1: MODEL NAME
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        Text {
                            text: "MODEL NAME"
                            color: Theme.textMuted
                            font.family: Theme.fontSans
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                            font.letterSpacing: 0.6
                        }
                        Text {
                            Layout.fillWidth: true
                            text: overviewPage.modelName
                            color: Theme.textPrimary
                            font.family: Theme.fontMono
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            wrapMode: Text.WordWrap
                        }
                    }

                    // Cell 2: ARCHITECTURE
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        Text {
                            text: "ARCHITECTURE"
                            color: Theme.textMuted
                            font.family: Theme.fontSans
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                            font.letterSpacing: 0.6
                        }
                        Text {
                            Layout.fillWidth: true
                            text: overviewPage.archText
                            color: Theme.textPrimary
                            font.family: Theme.fontMono
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            wrapMode: Text.WordWrap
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
                            text: overviewPage.checkpointFile
                            color: Theme.accentCyan
                            font.family: Theme.fontMono
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            elide: Text.ElideMiddle
                        }
                    }

                    // Cell 4: INPUTS
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        Text {
                            text: "INPUTS"
                            color: Theme.textMuted
                            font.family: Theme.fontSans
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                            font.letterSpacing: 0.6
                        }
                        Text {
                            Layout.fillWidth: true
                            text: overviewPage.inputsText
                            color: Theme.textPrimary
                            font.family: Theme.fontMono
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                            wrapMode: Text.WordWrap
                        }
                    }

                    // Cell 5: OPTIMIZER
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        Text {
                            text: "OPTIMIZER"
                            color: Theme.textMuted
                            font.family: Theme.fontSans
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                            font.letterSpacing: 0.6
                        }
                        Text {
                            Layout.fillWidth: true
                            text: overviewPage.optimizerText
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
                            text: overviewPage.collocationText
                            color: Theme.textPrimary
                            font.family: Theme.fontMono
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            wrapMode: Text.WordWrap
                        }
                    }

                    // Cell 7: DATASET RANGE & UNIT
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.columnSpan: overviewPage.availableWidth < 520 ? 2 : 3
                        spacing: 4
                        Text {
                            text: "DATASET RANGE & UNIT"
                            color: Theme.textMuted
                            font.family: Theme.fontSans
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                            font.letterSpacing: 0.6
                        }
                        Text {
                            Layout.fillWidth: true
                            text: overviewPage.tempRangeText
                            color: Theme.accentAmber
                            font.family: Theme.fontMono
                            font.pixelSize: 12
                            font.weight: Font.Bold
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
                targetText: overviewPage.pushedRmseText
                subtitle: "Pushed checkpoint · unit: " + overviewPage.unitText
                tooltipText: "Root mean square error for the pushed checkpoint on the test set."
                useLightGradient: true
                lightGradStart: Theme.metricBlueStart
                lightGradEnd: Theme.metricBlueEnd
            }

            AnimatedMetricCard {
                title: "RELATIVE L2 ERROR"
                targetText: overviewPage.pushedRelL2Text
                subtitle: "Pushed checkpoint · test set"
                tooltipText: "Normalized L2 error for the pushed checkpoint on the test set."
                useLightGradient: true
                lightGradStart: Theme.metricPurpleStart
                lightGradEnd: Theme.metricPurpleEnd
            }

            AnimatedMetricCard {
                title: "PHYSICS RESIDUAL"
                targetText: overviewPage.physicsResidualText
                subtitle: "Not reported for pushed checkpoint"
                tooltipText: "Physics residual is not available for the pushed checkpoint."
                useLightGradient: true
                lightGradStart: Theme.metricCyanStart
                lightGradEnd: Theme.metricCyanEnd
            }

            AnimatedMetricCard {
                title: "BOUNDARY ERROR"
                targetText: overviewPage.boundaryErrorText
                subtitle: "Not reported for pushed checkpoint"
                tooltipText: "Boundary error is not available for the pushed checkpoint."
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
                            "Model status: " + overviewPage.statusBadgeText + ". Pushed checkpoint test metrics (RMSE " + overviewPage.pushedRmseText + ", rel. L2 " + overviewPage.pushedRelL2Text + ") indicate high residual error.",
                            "Temperature unit: " + overviewPage.unitText + ". Must be confirmed against the training dataset specification.",
                            "Inputs cover " + overviewPage.inputsText + " with dataset temperature range " + overviewPage.tempRangeText + "; extrapolation outside this domain is unreliable."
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
                    // Top spacer keeps content clear of AeroCompanion when scrolled to the bottom
                }
            }
        }

        // Reserved bottom margin so LIMITATIONS text is never covered by AeroCompanion
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: aeroCompanion.minimized ? (aeroCompanion.height + 14) : (aeroCompanion.height + 10)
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

    // Floating AERO Companion Mascot + "Ask AERO" Button (bottom right; shrinks to button on narrow widths)
    AeroCompanion {
        id: aeroCompanion
        parent: overviewPage
        z: 110
        minimized: overviewPage.width < 900 || overviewPage.height < 560
        compact: !minimized && (overviewPage.width < 1180 || overviewPage.height < 640)
        x: Math.max(8, overviewPage.width - width - (minimized ? 8 : (compact ? 6 : 12)))
        y: Math.max(8, overviewPage.height - height - (minimized ? 8 : (compact ? 4 : 8)))
    }
}
