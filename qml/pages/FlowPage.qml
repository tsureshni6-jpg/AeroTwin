import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ".."
import "../components"

Item {
    id: flowPage

    property var probeHistory: [
        { x: 0.34, y: 0.62, u: 1.53, v: 0.08, p: 0.24 },
        { x: 0.02, y: 0.94, u: 0.89, v: 0.06, p: 0.02 },
        { x: 0.58, y: 0.26, u: 1.04, v: -0.09, p: 0.34 },
        { x: -0.17, y: 0.46, u: 2.14, v: -0.04, p: -0.19 },
        { x: 0.72, y: 0.82, u: 0.79, v: 0.07, p: 0.37 }
    ]
    property int selectedProbeIdx: 0

    readonly property var currentSample: AppState.sampleField(AppState.probeNormX, AppState.probeNormY)

    function recordProbe(nx, ny) {
        AppState.probeNormX = nx
        AppState.probeNormY = ny
        var s = AppState.sampleField(nx, ny)
        var entry = {
            x: Number(s.x.toFixed(2)),
            y: Number(s.y.toFixed(2)),
            u: Number(s.u.toFixed(2)),
            v: Number(s.v.toFixed(2)),
            p: Number(s.p.toFixed(2))
        }
        var next = [entry]
        for (var i = 0; i < Math.min(4, probeHistory.length); i++) {
            next.push(probeHistory[i])
        }
        probeHistory = next
        selectedProbeIdx = 0
    }

    function selectHistoryPoint(idx) {
        selectedProbeIdx = idx
        var pt = probeHistory[idx]
        var nx = (pt.x - AppState.domainXMin) / (AppState.domainXMax - AppState.domainXMin)
        var ny = 1.0 - (pt.y - AppState.domainYMin) / (AppState.domainYMax - AppState.domainYMin)
        AppState.probeNormX = Math.max(0.0, Math.min(1.0, nx))
        AppState.probeNormY = Math.max(0.0, Math.min(1.0, ny))
    }

    ScrollView {
        id: flowScroll
        anchors.fill: parent
        contentWidth: availableWidth
        bottomPadding: 24
        clip: true
        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
        ScrollBar.vertical: ScrollBar {
            id: flowVBar
            policy: ScrollBar.AsNeeded
            implicitWidth: 6
            padding: 0
            background: Item {}
            contentItem: Rectangle {
                radius: 3
                color: flowVBar.pressed ? Theme.accentPrimary
                     : (flowVBar.hovered ? Theme.textMuted
                     : (Theme.isDark ? Qt.rgba(1, 1, 1, 0.25) : Qt.rgba(20 / 255.0, 35 / 255.0, 63 / 255.0, 0.22)))
                opacity: (flowVBar.active || flowVBar.hovered || flowVBar.pressed) ? 0.95 : 0.45
                Behavior on opacity { NumberAnimation { duration: Theme.durationFast } }
            }
        }

    GridLayout {
        id: flowGrid
        width: flowScroll.availableWidth
        height: Math.max(implicitHeight, flowScroll.availableHeight)
        columns: flowScroll.availableWidth < 820 ? 1 : 2
        columnSpacing: 16
        rowSpacing: 16

        // Left: Main Spatial Flow Plot Card
        StatCard {
            Layout.fillWidth: true
            Layout.fillHeight: flowGrid.columns === 2
            Layout.minimumWidth: 0
            Layout.minimumHeight: flowGrid.columns === 1 ? 320 : 340
            title: (AppState.flowFieldMode === "Pressure p" ? "PRESSURE FIELD P · " : "VELOCITY MAGNITUDE |U| · ")
                   + (AppState.isCylinder ? "CYLINDER RE = 100" : "KOVASZNAY RE = 40")
            tooltipText: "Interactive 2D surrogate field rendered in perceptual Viridis colormap. Click anywhere to probe."

            headerExtra: Rectangle {
                implicitWidth: streamRow.implicitWidth + 22
                height: 26
                radius: 13
                color: AppState.streamlinesOverlay ? Theme.cardBgElevated : "transparent"
                border.width: 1
                border.color: AppState.streamlinesOverlay ? Theme.accentCyan : Theme.cardBorder

                Row {
                    id: streamRow
                    anchors.centerIn: parent
                    spacing: 6

                    Rectangle {
                        width: 6
                        height: 6
                        radius: 3
                        color: AppState.streamlinesOverlay ? Theme.accentCyanBright : Theme.textMuted
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        text: "Streamlines Overlay"
                        color: AppState.streamlinesOverlay ? Theme.textPrimary : Theme.textSecondary
                        font.family: Theme.fontSans
                        font.pixelSize: 11
                        font.weight: Font.Medium
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: AppState.streamlinesOverlay = !AppState.streamlinesOverlay
                }
            }

            bodyContent: ColumnLayout {
                anchors.fill: parent
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 16

                    // Field Canvas + Floating Probe Readout
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        FlowFieldCanvas {
                            id: mainFlowCanvas
                            anchors.fill: parent
                            colormap: "viridis"
                            fieldMode: AppState.flowFieldMode
                            isCylinder: AppState.isCylinder
                            showStreamlines: AppState.streamlinesOverlay
                            showCrosshair: true
                            interactive: true
                            crosshairNormX: AppState.probeNormX
                            crosshairNormY: AppState.probeNormY
                            gridCols: 120
                            gridRows: 90

                            onPointSampled: function(nx, ny) {
                                flowPage.recordProbe(nx, ny)
                            }
                        }

                        // Floating Point Probe Tooltip Card inside plot
                        Rectangle {
                            id: probePopup
                            width: 186
                            height: 92
                            radius: 9
                            color: Theme.isDark ? Theme.probeBgDark : Theme.probeBgLight
                            border.width: 1
                            border.color: Theme.isDark ? Theme.probeBorderDark : Theme.probeBorderLight

                            x: {
                                var px = AppState.probeNormX * mainFlowCanvas.width
                                return (px > width + 24) ? (px - width - 14) : (px + 14)
                            }
                            y: {
                                var py = AppState.probeNormY * mainFlowCanvas.height
                                return Math.max(10, Math.min(mainFlowCanvas.height - height - 10, py + 12))
                            }

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 4

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        text: "POINT PROBE"
                                        color: Theme.accentCyan
                                        font.family: Theme.fontSans
                                        font.pixelSize: 10
                                        font.weight: Font.Bold
                                        font.letterSpacing: 0.5
                                    }
                                    Item { Layout.fillWidth: true }
                                    Text {
                                        text: "(" + flowPage.currentSample.x.toFixed(2) + ", " + flowPage.currentSample.y.toFixed(2) + ")"
                                        color: Theme.textSecondary
                                        font.family: Theme.fontMono
                                        font.pixelSize: 10
                                    }
                                }

                                GridLayout {
                                    Layout.fillWidth: true
                                    columns: 4
                                    columnSpacing: 8
                                    rowSpacing: 2

                                    Text { text: "x"; color: Theme.textMuted; font.family: Theme.fontMono; font.pixelSize: 10 }
                                    Text { text: flowPage.currentSample.x.toFixed(3); color: Theme.textPrimary; font.family: Theme.fontMono; font.pixelSize: 10; font.weight: Font.Bold }
                                    Text { text: "y"; color: Theme.textMuted; font.family: Theme.fontMono; font.pixelSize: 10 }
                                    Text { text: flowPage.currentSample.y.toFixed(3); color: Theme.textPrimary; font.family: Theme.fontMono; font.pixelSize: 10; font.weight: Font.Bold }

                                    Text { text: "u"; color: Theme.textMuted; font.family: Theme.fontMono; font.pixelSize: 10 }
                                    Text { text: flowPage.currentSample.u.toFixed(3); color: Theme.accentAmber; font.family: Theme.fontMono; font.pixelSize: 10; font.weight: Font.Bold }
                                    Text { text: "v"; color: Theme.textMuted; font.family: Theme.fontMono; font.pixelSize: 10 }
                                    Text { text: flowPage.currentSample.v.toFixed(3); color: Theme.accentAmber; font.family: Theme.fontMono; font.pixelSize: 10; font.weight: Font.Bold }

                                    Text { text: "p"; color: Theme.textMuted; font.family: Theme.fontMono; font.pixelSize: 10 }
                                    Text {
                                        Layout.columnSpan: 3
                                        text: flowPage.currentSample.p.toFixed(3)
                                        color: Theme.accentCyan
                                        font.family: Theme.fontMono
                                        font.pixelSize: 10
                                        font.weight: Font.Bold
                                    }
                                }
                            }
                        }
                    }

                    // Right Viridis Colorbar
                    ColumnLayout {
                        Layout.preferredWidth: 44
                        Layout.fillHeight: true
                        spacing: 6

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: AppState.flowFieldMode === "Pressure p" ? "0.55" : (AppState.isCylinder ? "2.20" : "2.62")
                            color: Theme.textPrimary
                            font.family: Theme.fontMono
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                        }

                        Rectangle {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.preferredWidth: 10
                            Layout.fillHeight: true
                            radius: 5
                            gradient: Gradient {
                                GradientStop { position: 0.00; color: "#FDE725" }
                                GradientStop { position: 0.25; color: "#5EC962" }
                                GradientStop { position: 0.50; color: "#21918C" }
                                GradientStop { position: 0.75; color: "#3B528B" }
                                GradientStop { position: 1.00; color: "#440154" }
                            }
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: AppState.flowFieldMode === "Pressure p" ? "-0.50" : "0.00"
                            color: Theme.textPrimary
                            font.family: Theme.fontMono
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: AppState.flowFieldMode === "Pressure p" ? "PA" : "M/S"
                            color: Theme.textMuted
                            font.family: Theme.fontMono
                            font.pixelSize: 10
                        }
                    }
                }

                // Plot Domain Footer
                GridLayout {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    columns: flowScroll.availableWidth < 600 ? 1 : 2
                    columnSpacing: 12
                    rowSpacing: 2
                    Text {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        elide: Text.ElideRight
                        text: "Domain: x ∈ [" + AppState.domainXMin.toFixed(2) + ", " + AppState.domainXMax.toFixed(2)
                              + "], y ∈ [" + AppState.domainYMin.toFixed(2) + ", " + AppState.domainYMax.toFixed(2) + "]"
                        color: Theme.textMuted
                        font.family: Theme.fontMono
                        font.pixelSize: 11
                    }
                    Text {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        horizontalAlignment: flowScroll.availableWidth < 600 ? Text.AlignLeft : Text.AlignRight
                        elide: Text.ElideRight
                        text: "Click plot to sample point probe"
                        color: Theme.textMuted
                        font.family: Theme.fontSans
                        font.pixelSize: 11
                    }
                }
            }
        }

        // Right: Probe History Card
        StatCard {
            Layout.fillWidth: flowGrid.columns === 1
            Layout.preferredWidth: flowGrid.columns === 1 ? -1 : 285
            Layout.minimumWidth: flowGrid.columns === 1 ? 0 : 200
            Layout.fillHeight: flowGrid.columns === 2
            Layout.minimumHeight: probeBodyCol.implicitHeight + 68
            title: "PROBE HISTORY"
            tooltipText: "Last 5 sampled domain points. Click any item to jump the probe crosshair back to that location."
            rightLabel: "LAST 5 POINTS"

            bodyContent: ColumnLayout {
                id: probeBodyCol
                anchors.fill: parent
                spacing: 10

                Repeater {
                    model: flowPage.probeHistory
                    delegate: Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 58
                        radius: 10
                        property bool isSel: index === flowPage.selectedProbeIdx
                        color: isSel
                            ? (Theme.isDark ? Theme.tableSelDark : Theme.tableSelLight)
                            : Theme.cardBgInner
                        border.width: 1
                        border.color: isSel ? Theme.accentPurple : Theme.cardBorder

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 4

                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    text: "POINT #" + (index + 1)
                                    color: isSel ? Theme.accentCyan : Theme.textMuted
                                    font.family: Theme.fontSans
                                    font.pixelSize: 10
                                    font.weight: Font.Bold
                                }
                                Item { Layout.fillWidth: true }
                                Text {
                                    text: "(" + modelData.x.toFixed(2) + ", " + modelData.y.toFixed(2) + ")"
                                    color: Theme.textPrimary
                                    font.family: Theme.fontMono
                                    font.pixelSize: 11
                                    font.weight: Font.DemiBold
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    text: "u=" + modelData.u.toFixed(2) + " v=" + modelData.v.toFixed(2)
                                    color: Theme.accentAmber
                                    font.family: Theme.fontMono
                                    font.pixelSize: 11
                                    font.weight: Font.Medium
                                }
                                Item { Layout.fillWidth: true }
                                Text {
                                    text: "p=" + modelData.p.toFixed(2)
                                    color: Theme.textSecondary
                                    font.family: Theme.fontMono
                                    font.pixelSize: 11
                                }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: flowPage.selectHistoryPoint(index)
                        }
                    }
                }

                Item { Layout.fillHeight: true }

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: "Colormap"
                        color: Theme.textMuted
                        font.family: Theme.fontSans
                        font.pixelSize: 11
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: "Viridis (Perceptual)"
                        color: Theme.textPrimary
                        font.family: Theme.fontSans
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                }
            }
        }
    }
    }
}
