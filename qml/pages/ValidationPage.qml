import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ".."
import "../components"

ScrollView {
    id: validationScroll
    contentWidth: availableWidth
    bottomPadding: 24
    clip: true
    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
    ScrollBar.vertical: ScrollBar {
        id: valVBar
        policy: ScrollBar.AsNeeded
        implicitWidth: 6
        padding: 0
        background: Item {}
        contentItem: Rectangle {
            radius: 3
            color: valVBar.pressed ? Theme.accentPrimary
                 : (valVBar.hovered ? Theme.textMuted
                 : (Theme.isDark ? Qt.rgba(1, 1, 1, 0.25) : Qt.rgba(20 / 255.0, 35 / 255.0, 63 / 255.0, 0.22)))
            opacity: (valVBar.active || valVBar.hovered || valVBar.pressed) ? 0.95 : 0.45
            Behavior on opacity { NumberAnimation { duration: Theme.durationFast } }
        }
    }

ColumnLayout {
    id: validationPage
    width: validationScroll.availableWidth
    height: Math.max(implicitHeight, validationScroll.availableHeight)
    spacing: 16

    readonly property var mi: (typeof modelInfo !== "undefined" && modelInfo && modelInfo.data) ? modelInfo.data : ({})
    readonly property var miPushed: (mi && mi.pushed_checkpoint) ? mi.pushed_checkpoint : ({})
    readonly property var miExp: (mi && mi.experiment_run) ? mi.experiment_run : ({})
    readonly property string modelLabel: mi.model_name ? String(mi.model_name) : "2D transient heat PINN"
    readonly property string unitText: mi.temperature_unit ? String(mi.temperature_unit) : "Not confirmed"
    readonly property string statusBadgeText: mi.status ? String(mi.status) : "NOT VALIDATED"
    readonly property string pushedMseText: (miPushed.test_mse !== undefined && miPushed.test_mse !== null) ? Number(miPushed.test_mse).toFixed(3) : "Not available"
    readonly property string pushedRmseText: (miPushed.test_rmse !== undefined && miPushed.test_rmse !== null) ? Number(miPushed.test_rmse).toFixed(3) : "Not available"
    readonly property string pushedRelL2Text: (miPushed.relative_l2 !== undefined && miPushed.relative_l2 !== null) ? Number(miPushed.relative_l2).toFixed(4) : "Not available"
    readonly property string extraEpochsText: (miExp.epochs !== undefined && miExp.epochs !== null) ? String(miExp.epochs) : "Not recorded"
    readonly property string extraLossText: (miExp.final_training_loss !== undefined && miExp.final_training_loss !== null) ? Number(miExp.final_training_loss).toFixed(3) : "Not available"
    readonly property string extraRmseText: (miExp.test_rmse !== undefined && miExp.test_rmse !== null) ? Number(miExp.test_rmse).toFixed(3) : "Not available"
    readonly property string extraRelL2Text: (miExp.relative_l2 !== undefined && miExp.relative_l2 !== null) ? Number(miExp.relative_l2).toFixed(4) : "Not available"

    readonly property var syncSample: AppState.sampleField(AppState.probeNormX, AppState.probeNormY)

    // Top Card: Spatial Field Comparison
    StatCard {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        Layout.fillHeight: validationScroll.availableWidth >= 860
        Layout.minimumHeight: validationScroll.availableWidth < 860 ? 680 : 300
        title: "SPATIAL FIELD COMPARISON · " + validationPage.modelLabel.toUpperCase() + " (SAMPLE PREVIEW)"
        tooltipText: "Sample spatial comparison canvas preview with synced crosshairs. Real checkpoint metrics are shown below."
        rightLabel: "Sample preview · Synced crosshair"
        rightLabelColor: Theme.accentAmber

        bodyContent: GridLayout {
            anchors.fill: parent
            columns: validationScroll.availableWidth < 860 ? 1 : 3
            columnSpacing: 14
            rowSpacing: 14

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
                    Layout.minimumHeight: validationScroll.availableWidth < 860 ? 180 : 140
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
                        Layout.minimumHeight: validationScroll.availableWidth < 860 ? 180 : 140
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
                        Layout.minimumHeight: validationScroll.availableWidth < 860 ? 180 : 140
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

        GridLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            columns: validationScroll.availableWidth < 680 ? 1 : 2
            columnSpacing: 12
            rowSpacing: 4
            Text {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: "METRICS PANEL"
                color: Theme.textMuted
                font.family: Theme.fontSans
                font.pixelSize: 11
                font.weight: Font.DemiBold
                font.letterSpacing: 0.7
            }
            Text {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                horizontalAlignment: validationScroll.availableWidth < 680 ? Text.AlignLeft : Text.AlignRight
                wrapMode: Text.WordWrap
                text: "Status: " + validationPage.statusBadgeText + " · Unit: " + validationPage.unitText
                color: Theme.accentAmber
                font.family: Theme.fontMono
                font.pixelSize: 11
            }
        }

        GridLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            columns: validationScroll.availableWidth < 500 ? 1 : (validationScroll.availableWidth < 820 ? 2 : 4)
            columnSpacing: 14
            rowSpacing: 12

            MetricCard {
                title: "RMSE"
                statusText: validationPage.statusBadgeText
                statusTone: "warning"
                value: validationPage.pushedRmseText
                subtitle: "Pushed checkpoint · unit: " + validationPage.unitText
                tooltipText: "Test RMSE for pushed checkpoint aerotwin_pinn_2d.pth."
            }

            MetricCard {
                title: "RELATIVE L2"
                statusText: validationPage.statusBadgeText
                statusTone: "warning"
                value: validationPage.pushedRelL2Text
                subtitle: "Pushed checkpoint · test set"
                tooltipText: "Test relative L2 error for pushed checkpoint aerotwin_pinn_2d.pth."
            }

            MetricCard {
                title: "TEST MSE"
                statusText: validationPage.statusBadgeText
                statusTone: "warning"
                tooltipText: "Test MSE for the pushed checkpoint and final training loss for the extra experiment run."
                detailRows: [
                    { label: "Pushed MSE", value: validationPage.pushedMseText },
                    { label: "Exp. loss (" + validationPage.extraEpochsText + " ep)", value: validationPage.extraLossText }
                ]
            }

            MetricCard {
                title: "EXTRA RUN (EXPERIMENT)"
                statusText: "EXPERIMENT"
                statusTone: "warning"
                tooltipText: "Separate experiment run (" + validationPage.extraEpochsText + " epochs), not the pushed checkpoint."
                detailRows: [
                    { label: "Epochs", value: validationPage.extraEpochsText },
                    { label: "Test RMSE", value: validationPage.extraRmseText },
                    { label: "Relative L2", value: validationPage.extraRelL2Text }
                ]
            }
        }
    }
}
}
