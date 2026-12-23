import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ".."

Item {
    id: tourOverlay

    property bool active: false
    property int currentStep: 0
    property int sidebarWidth: 224
    property int headerHeight: 64

    signal stepChanged(int stepIndex)
    signal closed()

    readonly property var steps: [
        {
            title: "Step 1 of 6: Pick a page here",
            description: "Switch between Overview, Flow Visualization, Validation, Training and Comparison, Export, and AI Assistant.",
            targetType: "sidebar",
            page: 0
        },
        {
            title: "Step 2 of 6: Switch benchmarks & theme",
            description: "Toggle between the Kovasznay analytical flow and 2D Cylinder Wake, or switch between dark and light sky-blue themes.",
            targetType: "topbar",
            page: 0
        },
        {
            title: "Step 3 of 6: Inspect surrogate metrics",
            description: "Hover over any metric card or its info icon to view definitions for RMSE, Relative L2 error, PDE residuals, and boundary accuracy.",
            targetType: "metrics",
            page: 0
        },
        {
            title: "Step 4 of 6: Sample flow fields",
            description: "Click anywhere inside the flow plot to place a point probe, inspect velocity and pressure values, and toggle streamlines.",
            targetType: "canvas",
            page: 1
        },
        {
            title: "Step 5 of 6: Compare PINN vs ground truth",
            description: "Move the synced crosshair across Reference, Prediction, and Error fields while verifying pass/fail tolerances below.",
            targetType: "canvas",
            page: 2
        },
        {
            title: "Step 6 of 6: AI Assistant & Export",
            description: "Ask the research assistant about boundary errors or export structured CSV datasets and A4 LaTeX PDF validation reports.",
            targetType: "canvas",
            page: 5
        }
    ]

    visible: active
    anchors.fill: parent
    z: 1000

    // Compute spotlight target geometry based on currentStep
    readonly property string targetType: steps[currentStep].targetType
    readonly property real spotX: targetType === "sidebar" ? 2
        : (targetType === "topbar" ? Math.max(sidebarWidth + 20, width - 340)
        : sidebarWidth + 24)
    readonly property real spotY: targetType === "sidebar" ? 2
        : (targetType === "topbar" ? 10
        : (targetType === "metrics" ? 310 : headerHeight + 18))
    readonly property real spotW: targetType === "sidebar" ? sidebarWidth - 4
        : (targetType === "topbar" ? 320
        : (width - sidebarWidth - 48))
    readonly property real spotH: targetType === "sidebar" ? height - 4
        : (targetType === "topbar" ? 44
        : (targetType === "metrics" ? 140 : height - headerHeight - 36))

    // Dimmed overlay built from 4 surrounding rectangles around the spotlight cutout!
    Rectangle {
        x: 0; y: 0; width: parent.width; height: Math.max(0, tourOverlay.spotY)
        color: Theme.overlayScrim
    }
    Rectangle {
        x: 0; y: tourOverlay.spotY + tourOverlay.spotH
        width: parent.width; height: Math.max(0, parent.height - (tourOverlay.spotY + tourOverlay.spotH))
        color: Theme.overlayScrim
    }
    Rectangle {
        x: 0; y: tourOverlay.spotY
        width: Math.max(0, tourOverlay.spotX); height: tourOverlay.spotH
        color: Theme.overlayScrim
    }
    Rectangle {
        x: tourOverlay.spotX + tourOverlay.spotW; y: tourOverlay.spotY
        width: Math.max(0, parent.width - (tourOverlay.spotX + tourOverlay.spotW)); height: tourOverlay.spotH
        color: Theme.overlayScrim
    }

    // Swallow background clicks while tour is active
    MouseArea {
        anchors.fill: parent
        onClicked: {} // block pass-through
    }

    // Glowing cyan highlight border around the spotlighted region
    Rectangle {
        id: spotlightFrame
        x: tourOverlay.spotX
        y: tourOverlay.spotY
        width: tourOverlay.spotW
        height: tourOverlay.spotH
        radius: tourOverlay.targetType === "sidebar" ? 4 : 12
        color: "transparent"
        border.width: 1.5
        border.color: Theme.accentCyanBright

        Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        Behavior on y { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        Behavior on height { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
    }

    // Coachmark Callout Card
    Rectangle {
        id: coachmarkCard
        width: 320
        height: cardCol.implicitHeight + 36
        radius: 14
        color: Theme.tourCardBg
        border.width: 1.2
        border.color: Theme.tourCardBorder

        // Position neatly beside/below target while clamping inside window bounds
        x: {
            if (tourOverlay.targetType === "sidebar") return tourOverlay.sidebarWidth + 18
            if (tourOverlay.targetType === "topbar") return Math.max(tourOverlay.sidebarWidth + 20, tourOverlay.width - width - 28)
            return Math.min(tourOverlay.width - width - 28, tourOverlay.sidebarWidth + 44)
        }
        y: {
            if (tourOverlay.targetType === "sidebar") return 88
            if (tourOverlay.targetType === "topbar") return tourOverlay.headerHeight + 14
            if (tourOverlay.targetType === "metrics") return Math.max(80, tourOverlay.spotY - height - 16)
            return 104
        }

        Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        Behavior on y { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

        // Left pointer triangle when highlighting sidebar (matches guided-tour.png)
        Canvas {
            id: leftArrowCanvas
            visible: tourOverlay.targetType === "sidebar"
            width: 10
            height: 16
            anchors.right: parent.left
            anchors.rightMargin: -1
            y: 28
            Connections {
                target: Theme
                function onIsDarkChanged() { leftArrowCanvas.requestPaint() }
            }
            onPaint: {
                var ctx = getContext("2d")
                ctx.reset()
                ctx.beginPath()
                ctx.moveTo(10, 0)
                ctx.lineTo(0, 8)
                ctx.lineTo(10, 16)
                ctx.closePath()
                ctx.fillStyle = Theme.tourCardBg
                ctx.fill()
                ctx.strokeStyle = Theme.tourCardBorder
                ctx.lineWidth = 1.2
                ctx.beginPath()
                ctx.moveTo(10, 0)
                ctx.lineTo(0, 8)
                ctx.lineTo(10, 16)
                ctx.stroke()
            }
        }

        ColumnLayout {
            id: cardCol
            anchors.fill: parent
            anchors.margins: 18
            spacing: 12

            // Header: Compass + GUIDED TOUR + Step Counter
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Canvas {
                    id: tourCompassCanvas
                    width: 15
                    height: 15
                    Connections {
                        target: Theme
                        function onIsDarkChanged() { tourCompassCanvas.requestPaint() }
                    }
                    onPaint: {
                        var ctx = getContext("2d")
                        ctx.reset()
                        ctx.strokeStyle = Theme.accentCyan
                        ctx.lineWidth = 1.4
                        ctx.beginPath()
                        ctx.arc(7.5, 7.5, 6, 0, Math.PI * 2)
                        ctx.stroke()
                        ctx.beginPath()
                        ctx.moveTo(5, 10)
                        ctx.lineTo(6.8, 6.8)
                        ctx.lineTo(10, 5)
                        ctx.lineTo(8.2, 8.2)
                        ctx.closePath()
                        ctx.stroke()
                    }
                }

                Text {
                    text: "GUIDED TOUR"
                    color: Theme.accentCyan
                    font.family: Theme.fontSans
                    font.pixelSize: 11
                    font.weight: Font.Bold
                    font.letterSpacing: 0.7
                }

                Item { Layout.fillWidth: true }

                Text {
                    text: (tourOverlay.currentStep + 1) + " / " + tourOverlay.steps.length
                    color: Theme.textMuted
                    font.family: Theme.fontMono
                    font.pixelSize: 11
                    font.weight: Font.Medium
                }
            }

            // Title & Description
            Text {
                Layout.fillWidth: true
                text: tourOverlay.steps[tourOverlay.currentStep].title
                color: Theme.textPrimary
                font.family: Theme.fontSans
                font.pixelSize: 15
                font.weight: Font.Bold
                wrapMode: Text.WordWrap
            }

            Text {
                Layout.fillWidth: true
                text: tourOverlay.steps[tourOverlay.currentStep].description
                color: Theme.textSecondary
                font.family: Theme.fontSans
                font.pixelSize: 13
                lineHeight: 1.35
                wrapMode: Text.WordWrap
            }

            // Progress indicator pills/dots
            Row {
                spacing: 6
                Layout.topMargin: 2

                Repeater {
                    model: tourOverlay.steps.length
                    delegate: Rectangle {
                        width: index === tourOverlay.currentStep ? 18 : 6
                        height: 5
                        radius: 2.5
                        color: index === tourOverlay.currentStep
                            ? Theme.accentCyanBright
                            : (index < tourOverlay.currentStep ? Theme.accentPurple : Theme.cardBorderHover)
                        Behavior on width { NumberAnimation { duration: 180 } }
                    }
                }
            }

            // Footer buttons: Skip | Back | Next
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 4
                spacing: 8

                Rectangle {
                    implicitWidth: skipTxt.implicitWidth + 16
                    height: 30
                    radius: 8
                    color: skipMouse.containsMouse ? Theme.navHoverBg : "transparent"

                    Text {
                        id: skipTxt
                        anchors.centerIn: parent
                        text: "Skip"
                        color: Theme.textSecondary
                        font.family: Theme.fontSans
                        font.pixelSize: 12
                        font.weight: Font.Medium
                    }

                    MouseArea {
                        id: skipMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: tourOverlay.closed()
                    }
                }

                Item { Layout.fillWidth: true }

                Rectangle {
                    implicitWidth: 62
                    height: 30
                    radius: 8
                    opacity: tourOverlay.currentStep === 0 ? 0.45 : 1.0
                    color: backMouse.containsMouse && tourOverlay.currentStep > 0
                        ? Theme.cardBgElevated : "transparent"
                    border.width: 1
                    border.color: Theme.cardBorderHover

                    Text {
                        anchors.centerIn: parent
                        text: "Back"
                        color: Theme.textSecondary
                        font.family: Theme.fontSans
                        font.pixelSize: 12
                        font.weight: Font.Medium
                    }

                    MouseArea {
                        id: backMouse
                        anchors.fill: parent
                        enabled: tourOverlay.currentStep > 0
                        hoverEnabled: true
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: {
                            var prev = tourOverlay.currentStep - 1
                            tourOverlay.currentStep = prev
                            tourOverlay.stepChanged(tourOverlay.steps[prev].page)
                        }
                    }
                }

                Rectangle {
                    implicitWidth: 66
                    height: 30
                    radius: 8
                    color: nextMouse.containsMouse ? Theme.accentPurpleHover : Theme.accentPurple

                    Text {
                        anchors.centerIn: parent
                        text: tourOverlay.currentStep === tourOverlay.steps.length - 1 ? "Finish" : "Next"
                        color: "#FFFFFF"
                        font.family: Theme.fontSans
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        id: nextMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (tourOverlay.currentStep < tourOverlay.steps.length - 1) {
                                var nxt = tourOverlay.currentStep + 1
                                tourOverlay.currentStep = nxt
                                tourOverlay.stepChanged(tourOverlay.steps[nxt].page)
                            } else {
                                tourOverlay.closed()
                            }
                        }
                    }
                }
            }
        }
    }
}
