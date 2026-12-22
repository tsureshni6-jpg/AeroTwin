import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "."
import "components"
import "pages"

ApplicationWindow {
    id: root

    visible: true
    width: 1260
    height: 820
    minimumWidth: 960
    minimumHeight: 600
    title: "AeroTwin | PINN Workbench"
    color: Theme.windowBg
    opacity: 0

    property bool _fadedIn: false
    property var _visitedPages: ({})
    property var _staggerQueue: []

    function collectPageCards(rootItem) {
        if (!rootItem) return []
        var node = rootItem
        // Unwrap ScrollView contentItem (e.g. OverviewPage)
        if (node.contentItem && node.contentItem.children && node.contentItem.children.length > 0) {
            node = node.contentItem
        }
        // Step through single-child layout wrappers until we reach multiple cards/rows
        for (var depth = 0; depth < 3; depth++) {
            var vis = []
            var kids = node.children || []
            for (var i = 0; i < kids.length; i++) {
                var c = kids[i]
                if (c && c.visible && typeof c.opacity === "number" && c.width > 0 && c.height > 0) {
                    vis.push(c)
                }
            }
            if (vis.length === 1 && vis[0].children && vis[0].children.length > 1) {
                node = vis[0]
            } else {
                return vis
            }
        }
        return []
    }

    function flushStaggerQueue() {
        staggerTimer.stop()
        for (var i = 0; i < _staggerQueue.length; i++) {
            if (_staggerQueue[i]) _staggerQueue[i].opacity = 1
        }
        _staggerQueue = []
    }

    function startPageTransition(idx) {
        flushStaggerQueue()
        if (Theme.reduceMotion) {
            pageStack.opacity = 1
            pageSlide.y = 0
            return
        }
        pageTransition.restart()
        if (_visitedPages[idx]) return
        var visited = Object.assign({}, _visitedPages)
        visited[idx] = true
        _visitedPages = visited
        var page = pageStack.children[idx]
        var cards = collectPageCards(page)
        if (cards.length <= 1) return
        for (var j = 0; j < cards.length; j++) {
            cards[j].opacity = 0
        }
        _staggerQueue = cards
        staggerTimer.restart()
    }

    NumberAnimation {
        id: fadeInAnim
        target: root
        property: "opacity"
        from: 0
        to: 1
        duration: Theme.animSlow
        easing.type: Theme.easingOut
    }

    ParallelAnimation {
        id: pageTransition
        NumberAnimation {
            target: pageStack
            property: "opacity"
            from: 0.0
            to: 1.0
            duration: Theme.durationNormal
            easing.type: Theme.easingOut
        }
        NumberAnimation {
            target: pageSlide
            property: "y"
            from: 12
            to: 0
            duration: Theme.durationNormal
            easing.type: Theme.easingOut
        }
    }

    Component {
        id: cardFadeComp
        NumberAnimation {
            property: "opacity"
            from: 0
            to: 1
            duration: Theme.durationNormal
            easing.type: Theme.easingOut
            onFinished: destroy()
        }
    }

    Timer {
        id: staggerTimer
        interval: 40
        repeat: true
        onTriggered: {
            if (root._staggerQueue.length === 0) {
                stop()
                return
            }
            var item = root._staggerQueue.shift()
            if (!item) return
            if (Theme.reduceMotion) {
                item.opacity = 1
                root.flushStaggerQueue()
                return
            }
            var anim = cardFadeComp.createObject(root, { target: item })
            if (anim) anim.start()
            else item.opacity = 1
        }
    }

    onFrameSwapped: {
        if (!_fadedIn) {
            _fadedIn = true
            fadeInAnim.start()
        }
    }

    function setPage(idx) { AppState.currentPage = idx }
    function setDark(dark) { Theme.isDark = dark }
    function setCase(c) { AppState.selectedCase = c }
    function setTour(active, step) { AppState.tourStep = step; AppState.tourActive = active }

    readonly property var pageTitles: [
        "Overview",
        "Flow Visualization",
        "Validation",
        "Training and Comparison",
        "Export",
        "AI Assistant",
        "Live Monitoring",
        "Prediction",
        "Alerts"
    ]

    readonly property var validationSample: AppState.sampleField(AppState.probeNormX, AppState.probeNormY)

    // Bundled open-licence fonts: set source once TTF files are added to assets/fonts/
    // (leaving source empty when missing prevents Qt "Cannot load font" errors; Theme falls back to Segoe UI)
    FontLoader {
        id: fontSansLoader
        source: ""
        onStatusChanged: if (status === FontLoader.Ready) Theme.loadedFontSans = name
    }
    FontLoader {
        id: fontDisplayLoader
        source: ""
        onStatusChanged: if (status === FontLoader.Ready) Theme.loadedFontDisplay = name
    }
    FontLoader {
        id: fontMonoLoader
        source: ""
        onStatusChanged: if (status === FontLoader.Ready) Theme.loadedFontMono = name
    }

    // Subtle ambient top-left cyan glow + soft secondary purple depth
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: Theme.windowBgTop }
            GradientStop { position: 0.5; color: Theme.windowBg }
            GradientStop { position: 1.0; color: Theme.windowBg }
        }
        Rectangle {
            width: parent.width * 0.55
            height: parent.height * 0.45
            anchors.left: parent.left
            anchors.top: parent.top
            radius: width * 0.5
            color: Theme.glowCyanSoft
            opacity: Theme.isDark ? 0.25 : 0.18
            scale: 1.35
        }
        Rectangle {
            width: parent.width * 0.5
            height: parent.height * 0.45
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            radius: width * 0.5
            color: Theme.glowPurpleSoft
            opacity: Theme.isDark ? 0.22 : 0.14
            scale: 1.3
        }
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        // LEFT SIDEBAR
        Rectangle {
            id: sidebar
            Layout.preferredWidth: 224
            Layout.minimumWidth: 210
            Layout.fillHeight: true
            color: Theme.sidebarBg

            Behavior on color { ColorAnimation { duration: 150 } }

            // Right hairline divider
            Rectangle {
                width: 1
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                color: Theme.sidebarBorder
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                anchors.topMargin: 20
                anchors.bottomMargin: 16
                spacing: 6

                // Brand Header
                RowLayout {
                    Layout.fillWidth: true
                    Layout.bottomMargin: 22
                    spacing: 11

                    Item {
                        id: brandLogoWrap
                        width: 38
                        height: 38

                        // Soft cyan glow behind mark on hover
                        Rectangle {
                            anchors.centerIn: parent
                            width: 44
                            height: 44
                            radius: 22
                            color: Theme.glowCyan
                            opacity: brandLogoMouse.containsMouse ? 0.85 : 0.0
                            Behavior on opacity {
                                NumberAnimation {
                                    duration: Theme.durationNormal
                                    easing.type: Theme.easingOut
                                }
                            }
                        }

                        Image {
                            id: brandLogoMark
                            anchors.centerIn: parent
                            width: 34
                            height: 34
                            source: Qt.resolvedUrl("../assets/logo/aerotwin-mark.svg")
                            sourceSize: Qt.size(128, 128)
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                            mipmap: true
                            rotation: Theme.reduceMotion ? 0 : -45

                            NumberAnimation on rotation {
                                running: !Theme.reduceMotion
                                from: -45
                                to: 0
                                duration: Theme.durationSlow
                                easing.type: Theme.easingOut
                            }
                        }

                        MouseArea {
                            id: brandLogoMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.NoButton
                        }
                    }

                    ColumnLayout {
                        spacing: 1
                        Text {
                            text: "AeroTwin"
                            color: Theme.textPrimary
                            font.family: Theme.fontSans
                            font.pixelSize: 16
                            font.weight: Font.Bold
                        }
                        Text {
                            text: "PINN WORKBENCH"
                            color: Theme.textMuted
                            font.family: Theme.fontSans
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                            font.letterSpacing: 1.1
                        }
                    }
                }

                // Navigation Buttons
                SidebarButton {
                    label: "Overview"
                    iconType: "home"
                    active: AppState.currentPage === 0
                    onClicked: AppState.currentPage = 0
                }
                SidebarButton {
                    label: "Flow Visualization"
                    iconType: "waves"
                    active: AppState.currentPage === 1
                    onClicked: AppState.currentPage = 1
                }
                SidebarButton {
                    label: "Validation"
                    iconType: "bars"
                    active: AppState.currentPage === 2
                    onClicked: AppState.currentPage = 2
                }
                SidebarButton {
                    label: "Training and\nComparison"
                    iconType: "trend"
                    active: AppState.currentPage === 3
                    onClicked: AppState.currentPage = 3
                }
                SidebarButton {
                    label: "Export"
                    iconType: "download"
                    active: AppState.currentPage === 4
                    onClicked: AppState.currentPage = 4
                }
                SidebarButton {
                    label: "AI Assistant"
                    iconType: "sparkle"
                    active: AppState.currentPage === 5
                    onClicked: AppState.currentPage = 5
                }
                SidebarButton {
                    label: "Live Monitoring"
                    iconType: "trend"
                    active: AppState.currentPage === 6
                    onClicked: AppState.currentPage = 6
                }
                SidebarButton {
                    label: "Prediction"
                    iconType: "trend"
                    active: AppState.currentPage === 7
                    onClicked: AppState.currentPage = 7
                }
                SidebarButton {
                    label: "Alerts"
                    iconType: "bars"
                    active: AppState.currentPage === 8
                    onClicked: AppState.currentPage = 8
                }

                Item { Layout.fillHeight: true }

                // Guided Tour Button
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 36
                    radius: 8
                    color: tourBtnMouse.containsMouse ? Theme.navHoverBg : "transparent"
                    border.width: 1
                    border.color: Theme.sidebarBorder

                    Row {
                        anchors.centerIn: parent
                        spacing: 8

                        Canvas {
                            width: 14
                            height: 14
                            anchors.verticalCenter: parent.verticalCenter
                            onPaint: {
                                var ctx = getContext("2d")
                                ctx.reset()
                                ctx.strokeStyle = Theme.accentCyan
                                ctx.lineWidth = 1.4
                                ctx.beginPath()
                                ctx.arc(7, 7, 5.5, 0, Math.PI * 2)
                                ctx.stroke()
                                ctx.beginPath()
                                ctx.moveTo(4.8, 9.2)
                                ctx.lineTo(6.3, 6.3)
                                ctx.lineTo(9.2, 4.8)
                                ctx.lineTo(7.7, 7.7)
                                ctx.closePath()
                                ctx.stroke()
                            }
                        }

                        Text {
                            text: "Guided tour"
                            color: Theme.textPrimary
                            font.family: Theme.fontSans
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    MouseArea {
                        id: tourBtnMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            AppState.tourStep = 0
                            AppState.currentPage = 0
                            AppState.tourActive = true
                        }
                    }
                }

                // Bottom Status Indicator
                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 8
                    Layout.leftMargin: 4
                    spacing: 8

                    Rectangle {
                        width: 7
                        height: 7
                        radius: 3.5
                        color: Theme.statusGreen
                    }

                    Text {
                        text: "Model loaded"
                        color: Theme.textSecondary
                        font.family: Theme.fontSans
                        font.pixelSize: 12
                    }
                }
            }
        }

        // RIGHT WORKSPACE AREA
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            // Top Header Bar
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 64
                color: "transparent"

                Rectangle {
                    height: 1
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    color: Theme.headerBorder
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.spaceXl
                    anchors.rightMargin: Theme.spaceXl
                    spacing: Theme.spaceMd

                    // Page Title
                    Text {
                        text: root.pageTitles[AppState.currentPage]
                        color: Theme.textPrimary
                        font.family: Theme.fontDisplay
                        font.pixelSize: Theme.typeTitle
                        font.weight: Font.Bold
                        font.letterSpacing: -0.4
                        elide: Text.ElideRight
                        Layout.maximumWidth: root.width < 1050 ? 210 : 320
                    }

                    // Page 0 inline equation
                    Text {
                        visible: AppState.currentPage === 0
                        text: AppState.equationText
                        color: Theme.textMuted
                        font.family: Theme.fontMono
                        font.pixelSize: 11
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }

                    // Page 2 inline synced crosshair telemetry
                    Text {
                        visible: AppState.currentPage === 2
                        text: "Sync (" + root.validationSample.x.toFixed(2) + ", " + root.validationSample.y.toFixed(2) + ")"
                              + "  ·  Ref: " + root.validationSample.mag.toFixed(3)
                              + "  ·  Pred: " + root.validationSample.pred.toFixed(3)
                              + "  ·  |Err|: " + root.validationSample.err.toExponential(1)
                        color: Theme.textSecondary
                        font.family: Theme.fontMono
                        font.pixelSize: 11
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }

                    Item {
                        Layout.fillWidth: true
                        visible: AppState.currentPage !== 0 && AppState.currentPage !== 2
                    }

                    // Page 5 (AI Assistant) Voice Toolbar Pill
                    Rectangle {
                        visible: AppState.currentPage === 5
                        height: 32
                        implicitWidth: voiceRow.implicitWidth + 16
                        radius: 16
                        color: Theme.pillBg
                        border.width: 1
                        border.color: Theme.pillBorder

                        RowLayout {
                            id: voiceRow
                            anchors.centerIn: parent
                            spacing: 8

                            Rectangle {
                                height: 22
                                implicitWidth: vTxt.implicitWidth + 14
                                radius: 11
                                color: AppState.voiceOn ? Theme.accentPurpleSoft : "transparent"
                                Text {
                                    id: vTxt
                                    anchors.centerIn: parent
                                    text: AppState.voiceOn ? "🔊 VOICE ON" : "🔇 MUTED"
                                    color: AppState.voiceOn ? Theme.accentCyan : Theme.textMuted
                                    font.family: Theme.fontSans
                                    font.pixelSize: 10
                                    font.weight: Font.Bold
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: AppState.voiceOn = !AppState.voiceOn
                                }
                            }

                            Text {
                                text: AppState.voiceGender + " ▾"
                                color: Theme.textPrimary
                                font.family: Theme.fontSans
                                font.pixelSize: 11
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: AppState.voiceGender = (AppState.voiceGender === "Female" ? "Male" : "Female")
                                }
                            }

                            Text {
                                text: AppState.voiceSpeed.toFixed(1) + "x"
                                color: Theme.accentAmber
                                font.family: Theme.fontMono
                                font.pixelSize: 11
                                font.weight: Font.Bold
                            }

                            Slider {
                                id: speedSlider
                                Layout.preferredWidth: 56
                                from: 0.75
                                to: 1.5
                                stepSize: 0.25
                                value: AppState.voiceSpeed
                                onMoved: AppState.voiceSpeed = value

                                background: Rectangle {
                                    x: speedSlider.leftPadding
                                    y: speedSlider.topPadding + speedSlider.availableHeight / 2 - height / 2
                                    implicitWidth: 56
                                    implicitHeight: 4
                                    width: speedSlider.availableWidth
                                    height: 4
                                    radius: 2
                                    color: Theme.cardBorder

                                    Rectangle {
                                        width: speedSlider.visualPosition * parent.width
                                        height: parent.height
                                        color: Theme.accentPurple
                                        radius: 2
                                    }
                                }

                                handle: Rectangle {
                                    x: speedSlider.leftPadding + speedSlider.visualPosition * (speedSlider.availableWidth - width)
                                    y: speedSlider.topPadding + speedSlider.availableHeight / 2 - height / 2
                                    width: 12
                                    height: 12
                                    radius: 6
                                    color: "#FFFFFF"
                                    border.color: Theme.accentPurple
                                    border.width: 2
                                }
                            }

                            Rectangle {
                                height: 22
                                implicitWidth: 46
                                radius: 11
                                color: Theme.cardBgInner
                                border.width: 1
                                border.color: Theme.cardBorder
                                Text {
                                    anchors.centerIn: parent
                                    text: "● STOP"
                                    color: Theme.accentPink
                                    font.family: Theme.fontSans
                                    font.pixelSize: 10
                                    font.weight: Font.Bold
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: AppState.assistantSpeaking = false
                                }
                            }
                        }
                    }

                    // Page 1 (Flow Visualization) Field Mode Selector Pill
                    Rectangle {
                        visible: AppState.currentPage === 1
                        height: 32
                        implicitWidth: modeRow.implicitWidth + 8
                        radius: 16
                        color: Theme.pillBg
                        border.width: 1
                        border.color: Theme.pillBorder

                        Row {
                            id: modeRow
                            anchors.centerIn: parent
                            spacing: 2

                            Repeater {
                                model: ["Velocity u, v", "Pressure p", "Streamlines"]
                                delegate: Rectangle {
                                    height: 24
                                    implicitWidth: modeLbl.implicitWidth + 18
                                    radius: 12
                                    property bool activeMode: AppState.flowFieldMode === modelData
                                    color: activeMode ? Theme.accentCyan : "transparent"

                                    Text {
                                        id: modeLbl
                                        anchors.centerIn: parent
                                        text: modelData
                                        color: activeMode ? "#061024" : Theme.textSecondary
                                        font.family: Theme.fontSans
                                        font.pixelSize: 11
                                        font.weight: activeMode ? Font.Bold : Font.Medium
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: AppState.flowFieldMode = modelData
                                    }
                                }
                            }
                        }
                    }

                    // Case Segmented Control: Kovasznay | Cylinder
                    Rectangle {
                        height: 32
                        implicitWidth: caseRow.implicitWidth + 8
                        radius: 16
                        color: Theme.pillBg
                        border.width: 1
                        border.color: Theme.pillBorder

                        Row {
                            id: caseRow
                            anchors.centerIn: parent
                            spacing: 2

                            Repeater {
                                model: ["Kovasznay", "Cylinder"]
                                delegate: Rectangle {
                                    height: 24
                                    implicitWidth: caseLbl.implicitWidth + 22
                                    radius: 12
                                    property bool isCur: AppState.selectedCase === modelData
                                    color: isCur ? Theme.accentPurple : "transparent"

                                    Text {
                                        id: caseLbl
                                        anchors.centerIn: parent
                                        text: modelData
                                        color: isCur ? "#FFFFFF" : Theme.textSecondary
                                        font.family: Theme.fontSans
                                        font.pixelSize: 12
                                        font.weight: isCur ? Font.DemiBold : Font.Medium
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: AppState.selectedCase = modelData
                                    }
                                }
                            }
                        }
                    }

                    // Reduce motion Toggle Button
                    Rectangle {
                        id: motionToggleBtn
                        width: 32
                        height: 32
                        radius: 16
                        color: motionBtnMouse.containsMouse ? Theme.cardBgElevated : (Theme.reduceMotion ? Theme.accentPurpleSoft : Theme.pillBg)
                        border.width: 1
                        border.color: Theme.reduceMotion ? Theme.accentCyan : Theme.pillBorder

                        Behavior on color { ColorAnimation { duration: Theme.durationFast; easing.type: Theme.easingOut } }
                        Behavior on border.color { ColorAnimation { duration: Theme.durationFast; easing.type: Theme.easingOut } }

                        Canvas {
                            id: motionIconCanvas
                            anchors.centerIn: parent
                            width: 16
                            height: 16
                            property bool reduced: Theme.reduceMotion
                            property bool dark: Theme.isDark
                            onReducedChanged: requestPaint()
                            onDarkChanged: requestPaint()
                            Component.onCompleted: requestPaint()

                            onPaint: {
                                var ctx = getContext("2d")
                                ctx.reset()
                                ctx.strokeStyle = Theme.reduceMotion ? Theme.accentCyan : Theme.textSecondary
                                ctx.lineWidth = 1.5
                                ctx.lineCap = "round"
                                if (Theme.reduceMotion) {
                                    // Pause bars icon when motion is reduced
                                    ctx.beginPath()
                                    ctx.moveTo(6, 4.5); ctx.lineTo(6, 11.5)
                                    ctx.moveTo(10, 4.5); ctx.lineTo(10, 11.5)
                                    ctx.stroke()
                                } else {
                                    // Gentle motion wave icon when animations are active
                                    ctx.beginPath()
                                    ctx.moveTo(2.5, 8)
                                    ctx.bezierCurveTo(5, 4, 7, 12, 9.5, 8)
                                    ctx.bezierCurveTo(11, 5.5, 12.5, 10.5, 13.5, 8)
                                    ctx.stroke()
                                }
                            }
                        }

                        MouseArea {
                            id: motionBtnMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Theme.reduceMotion = !Theme.reduceMotion
                        }

                        ToolTip.visible: motionBtnMouse.containsMouse
                        ToolTip.delay: 300
                        ToolTip.text: Theme.reduceMotion ? "Reduce motion: ON (click to enable animations)" : "Reduce motion: OFF (click to reduce animations)"
                    }

                    // Dark / Light Theme Toggle Button
                    Rectangle {
                        id: themeToggleBtn
                        width: 32
                        height: 32
                        radius: 16
                        color: themeBtnMouse.containsMouse ? Theme.cardBgElevated : Theme.pillBg
                        border.width: 1
                        border.color: Theme.pillBorder

                        Canvas {
                            id: themeIconCanvas
                            anchors.centerIn: parent
                            width: 16
                            height: 16
                            property bool dark: Theme.isDark
                            onDarkChanged: requestPaint()
                            Component.onCompleted: requestPaint()

                            onPaint: {
                                var ctx = getContext("2d")
                                ctx.reset()
                                ctx.strokeStyle = Theme.textSecondary
                                ctx.fillStyle = Theme.textSecondary
                                ctx.lineWidth = 1.4
                                ctx.lineCap = "round"

                                if (Theme.isDark) {
                                    // Sun icon in dark mode (click for light)
                                    ctx.beginPath()
                                    ctx.arc(8, 8, 3, 0, Math.PI * 2)
                                    ctx.stroke()
                                    for (var i = 0; i < 8; i++) {
                                        var ang = (i * Math.PI) / 4
                                        ctx.beginPath()
                                        ctx.moveTo(8 + Math.cos(ang) * 4.8, 8 + Math.sin(ang) * 4.8)
                                        ctx.lineTo(8 + Math.cos(ang) * 6.5, 8 + Math.sin(ang) * 6.5)
                                        ctx.stroke()
                                    }
                                } else {
                                    // Crescent moon icon in light mode
                                    ctx.beginPath()
                                    ctx.arc(8.5, 8, 5, 0.32 * Math.PI, 1.68 * Math.PI)
                                    ctx.arc(11.2, 8, 4.1, 1.48 * Math.PI, 0.52 * Math.PI, true)
                                    ctx.closePath()
                                    ctx.stroke()
                                }
                            }
                        }

                        MouseArea {
                            id: themeBtnMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Theme.isDark = !Theme.isDark
                        }

                        ToolTip.visible: themeBtnMouse.containsMouse
                        ToolTip.delay: 300
                        ToolTip.text: Theme.isDark ? "Switch to light sky-blue theme" : "Switch to dark theme"
                    }

                    // Help / Tour Trigger Button (?)
                    Rectangle {
                        width: 32
                        height: 32
                        radius: 16
                        color: helpBtnMouse.containsMouse ? Theme.cardBgElevated : Theme.pillBg
                        border.width: 1
                        border.color: Theme.pillBorder

                        Text {
                            anchors.centerIn: parent
                            text: "?"
                            color: Theme.textSecondary
                            font.family: Theme.fontSans
                            font.pixelSize: 13
                            font.weight: Font.Bold
                        }

                        MouseArea {
                            id: helpBtnMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                AppState.tourStep = 0
                                AppState.currentPage = 0
                                AppState.tourActive = true
                            }
                        }

                        ToolTip.visible: helpBtnMouse.containsMouse
                        ToolTip.delay: 300
                        ToolTip.text: "Launch guided tour"
                    }
                }
            }

            // StackLayout holding the 9 Pages with calm fade-in + slide-up on switch
            StackLayout {
                id: pageStack
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.margins: root.width < 1100 ? Theme.spaceLg : Theme.spaceXl
                currentIndex: AppState.currentPage

                transform: Translate {
                    id: pageSlide
                    y: 0
                }

                onCurrentIndexChanged: root.startPageTransition(currentIndex)
                Component.onCompleted: root.startPageTransition(currentIndex)

                OverviewPage {}
                FlowPage {}
                ValidationPage {}
                TrainingPage {}
                ExportPage {}
                AssistantPage {}
                MonitoringPage {}
                PredictionPage{}
                AlertsPage{}
            }
        }
    }

    // GUIDED TOUR OVERLAY
    TourOverlay {
        active: AppState.tourActive
        currentStep: AppState.tourStep
        sidebarWidth: sidebar.width
        headerHeight: 64

        onStepChanged: function(pageIdx) {
            AppState.tourStep = currentStep
            AppState.currentPage = pageIdx
        }

        onClosed: {
            AppState.tourActive = false
        }
    }
}
