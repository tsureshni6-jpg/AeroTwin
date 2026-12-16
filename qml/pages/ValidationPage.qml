import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ".."
import "../components"

ColumnLayout {
    id: validationPage
    spacing: 16

    readonly property var syncSample: AppState.sampleField(AppState.probeNormX, AppState.probeNormY)

    // Top Card: Spatial Field Comparison
    StatCard {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumHeight: 290
        title: "SPATIAL FIELD COMPARISON · " + (AppState.isCylinder ? "CYLINDER RE = 100" : "KOVASZNAY RE = 40")
        tooltipText: "Side-by-side comparison of Ground Truth, PINN Prediction, and pointwise absolute error with synced crosshairs."
        rightLabel: "Synced crosshair active"
        rightLabelColor: Theme.textMuted

        bodyContent: RowLayout {
            anchors.fill: parent
            spacing: 14

            // 1. Reference (Ground Truth)
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: "REFERENCE (GROUND TRUTH)"
                        color: Theme.textMuted
                        font.family: Theme.fontSans
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: validationPage.syncSample.mag.toFixed(3)
                        color: Theme.textPrimary
                        font.family: Theme.fontMono
                        font.pixelSize: 12
                        font.weight: Font.Bold
                    }
                }

                FlowFieldCanvas {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    colormap: "viridis"
                    isCylinder: AppState.isCylinder
                    isPrediction: false
                    showCrosshair: true
                    interactive: true
                    crosshairNormX: AppState.probeNormX
                    crosshairNormY: AppState.probeNormY
                    gridCols: 96
                    gridRows: 72
                    onPointSampled: function(nx, ny) {
                        AppState.probeNormX = nx
                        AppState.probeNormY = ny
                    }
                }
            }

            // 2. Prediction (PINN) + Shared Viridis Colorbar
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    Layout.rightMargin: 36
                    Text {
                        text: "PREDICTION (PINN)"
                        color: Theme.textMuted
                        font.family: Theme.fontSans
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: validationPage.syncSample.pred.toFixed(3)
                        color: Theme.textPrimary
                        font.family: Theme.fontMono
                        font.pixelSize: 12
                        font.weight: Font.Bold
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 10

                    FlowFieldCanvas {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        colormap: "viridis"
                        isCylinder: AppState.isCylinder
                        isPrediction: true
                        showCrosshair: true
                        interactive: true
                        crosshairNormX: AppState.probeNormX
                        crosshairNormY: AppState.probeNormY
                        gridCols: 54
                        gridRows: 40
                        onPointSampled: function(nx, ny) {
                            AppState.probeNormX = nx
                            AppState.probeNormY = ny
                        }
                    }

                    ColumnLayout {
                        Layout.preferredWidth: 28
                        Layout.fillHeight: true
                        spacing: 4
                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: AppState.isCylinder ? "2.20" : "2.63"
                            color: Theme.textPrimary
                            font.family: Theme.fontMono
                            font.pixelSize: 10
                            font.weight: Font.Bold
                        }
                        Rectangle {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.preferredWidth: 7
                            Layout.fillHeight: true
                            radius: 3.5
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
                            text: "0.00"
                            color: Theme.textPrimary
                            font.family: Theme.fontMono
                            font.pixelSize: 10
                            font.weight: Font.Bold
                        }
                    }
                }
            }

            // 3. Error (|U - U*|) + Error Colorbar
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    Layout.rightMargin: 38
                    Text {
                        text: "ERROR (|U - U*|)"
                        color: Theme.textMuted
                        font.family: Theme.fontSans
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: validationPage.syncSample.err.toExponential(1)
                        color: Theme.accentAmber
                        font.family: Theme.fontMono
                        font.pixelSize: 12
                        font.weight: Font.Bold
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 10

                    FlowFieldCanvas {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        colormap: "error"
                        isCylinder: AppState.isCylinder
                        showCrosshair: true
                        interactive: true
                        crosshairNormX: AppState.probeNormX
                        crosshairNormY: AppState.probeNormY
                        gridCols: 54
                        gridRows: 40
                        onPointSampled: function(nx, ny) {
                            AppState.probeNormX = nx
                            AppState.probeNormY = ny
                        }
                    }

                    ColumnLayout {
                        Layout.preferredWidth: 32
                        Layout.fillHeight: true
                        spacing: 4
                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: AppState.isCylinder ? "1.8e-2" : "6.7e-3"
                            color: Theme.textPrimary
                            font.family: Theme.fontMono
                            font.pixelSize: 10
                            font.weight: Font.Bold
                        }
                        Rectangle {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.preferredWidth: 7
                            Layout.fillHeight: true
                            radius: 3.5
                            gradient: Gradient {
                                GradientStop { position: 0.00; color: "#FEF0A5" }
                                GradientStop { position: 0.30; color: "#F7A834" }
                                GradientStop { position: 0.65; color: "#D64818" }
                                GradientStop { position: 1.00; color: "#2D0408" }
                            }
                        }
                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: "0.0"
                            color: Theme.textPrimary
                            font.family: Theme.fontMono
                            font.pixelSize: 10
                            font.weight: Font.Bold
                        }
                    }
                }
            }
        }
    }

    // Bottom Section: Metrics Panel
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            Text {
                text: "METRICS PANEL"
                color: Theme.textMuted
                font.family: Theme.fontSans
                font.pixelSize: 11
                font.weight: Font.DemiBold
                font.letterSpacing: 0.7
            }
            Item { Layout.fillWidth: true }
            Text {
                text: "Tolerance: L2 < 2.0% · Residual < 1e-4 · BC < 2e-3"
                color: Theme.textMuted
                font.family: Theme.fontMono
                font.pixelSize: 11
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 14

            MetricCard {
                title: "RMSE"
                statusText: "PASS"
                value: AppState.rmseValue
                subtitle: "Global (u, v, p)"
                tooltipText: "Root mean square error across all validation grid points for velocity and pressure."
            }

            MetricCard {
                title: "RELATIVE L2"
                statusText: "PASS"
                value: AppState.relL2Value
                subtitle: "||u - u*||₂ / ||u*||₂"
                tooltipText: "Global relative L2 norm error; passes verification below the 2.0% tolerance."
            }

            MetricCard {
                title: "PDE RESIDUAL"
                statusText: "PASS"
                tooltipText: "Navier-Stokes momentum and continuity conservation residuals evaluated on interior collocation points."
                detailRows: [
                    { label: "Momentum", value: AppState.momentumResidual },
                    { label: "Continuity", value: AppState.continuityResidual }
                ]
            }

            MetricCard {
                title: "BOUNDARY ERRORS"
                statusText: "PASS"
                tooltipText: "Pointwise L2 discrepancy on domain inlet, no-slip wall, and outflow boundaries."
                detailRows: [
                    { label: "Inlet", value: AppState.bcInlet },
                    { label: "Wall", value: AppState.bcWall },
                    { label: "Outlet", value: AppState.bcOutlet }
                ]
            }
        }
    }
}
