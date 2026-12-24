import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Effects
import QtQuick.Layouts
import "."
import "components"
import "pages"

ApplicationWindow {
    id: root

    visible: true
    visibility: Window.Maximized
    minimumWidth: 640
    minimumHeight: 480
    title: "AeroTwin | PINN Workbench"
    color: Theme.windowBg
    opacity: 0

    readonly property bool isNarrowWidth: root.width < 900
    readonly property bool isCompactWidth: root.width < 1240
    readonly property bool isCompactHeight: root.height < 680
    readonly property bool wrapHeaderControls: root.isNarrowWidth || (root.isCompactWidth && (AppState.currentPage === 1 || AppState.currentPage === 5))

    // Safe access to backend context properties (works in both main_login.py and main_qml.py)
    readonly property bool hasAlertManager: (typeof alertManager !== "undefined" && alertManager !== null)
    readonly property bool hasUserProfile: (typeof userProfile !== "undefined" && userProfile !== null)
    readonly property bool hasVoiceAssistant: (typeof voiceAssistant !== "undefined" && voiceAssistant !== null)
    readonly property bool aeroMicActive: hasVoiceAssistant && voiceAssistant.micEnabled && voiceAssistant.state !== "OFF"
    readonly property string displayUserName: {
        if (hasUserProfile && userProfile.displayName && userProfile.displayName.length > 0)
            return userProfile.displayName
        if (typeof currentUser !== "undefined" && currentUser !== null && String(currentUser).trim().length > 0)
            return String(currentUser).trim()
        return "Guest"
    }
    readonly property string displayUserInitials: {
        if (hasUserProfile && userProfile.initials && userProfile.initials.length > 0)
            return userProfile.initials
        var parts = displayUserName.split(/[\s._-]+/).filter(function(p) { return p.length > 0 })
        if (parts.length >= 2)
            return (parts[0][0] + parts[1][0]).toUpperCase()
        return displayUserName.slice(0, 2).toUpperCase()
    }
    readonly property color displayUserColor: hasUserProfile ? userProfile.avatarColor : Theme.accentPurple
    property int unackedAlertCount: 0

    function refreshUnackedAlerts() {
        if (!hasAlertManager) {
            unackedAlertCount = 0
            return
        }
        var h = alertManager.history || []
        var n = 0
        for (var i = 0; i < h.length; i++) {
            if (!h[i].acknowledged) n++
        }
        unackedAlertCount = n
    }

    Connections {
        target: root.hasAlertManager ? alertManager : null
        function onHistoryChanged() { root.refreshUnackedAlerts() }
        function onAlertRaised() { root.refreshUnackedAlerts() }
    }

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

    // Reusable inline header pills (avoids duplicating controls when wrapping on compact widths)
    component VoiceToolbarPill: Rectangle {
        Layout.preferredHeight: 32
        Layout.preferredWidth: voiceRow.implicitWidth + 16
        Layout.alignment: Qt.AlignVCenter
        radius: 16
        color: Theme.pillBg
        border.width: 1
        border.color: Theme.pillBorder

        RowLayout {
            id: voiceRow
            anchors.centerIn: parent
            spacing: 8

            Rectangle {
                Layout.preferredHeight: 22
                Layout.preferredWidth: vTxt.implicitWidth + 14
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
                    onClicked: {
                        AppState.voiceOn = !AppState.voiceOn
                        if (!AppState.voiceOn && typeof voiceBridge !== "undefined" && voiceBridge !== null) {
                            voiceBridge.stop()
                            AppState.assistantSpeaking = false
                        }
                    }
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
                Layout.preferredHeight: 22
                Layout.preferredWidth: 46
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
                    onClicked: {
                        if (typeof voiceBridge !== "undefined" && voiceBridge !== null) {
                            voiceBridge.stop()
                        }
                        AppState.assistantSpeaking = false
                    }
                }
            }
        }
    }

    component FlowModePill: Rectangle {
        Layout.preferredHeight: 32
        Layout.preferredWidth: modeRow.implicitWidth + 8
        Layout.alignment: Qt.AlignVCenter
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
                    id: modeChip
                    required property string modelData
                    height: 24
                    implicitWidth: modeLbl.implicitWidth + 18
                    radius: 12
                    property bool activeMode: AppState.flowFieldMode === modeChip.modelData
                    color: activeMode ? Theme.accentCyan : "transparent"

                    Text {
                        id: modeLbl
                        anchors.centerIn: parent
                        text: modeChip.modelData
                        color: modeChip.activeMode ? (Theme.isDark ? Theme.darkOnAccentText : Theme.onAccentText) : Theme.textSecondary
                        font.family: Theme.fontSans
                        font.pixelSize: 11
                        font.weight: modeChip.activeMode ? Font.Bold : Font.Medium
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: AppState.flowFieldMode = modeChip.modelData
                    }
                }
            }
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
        "Alerts",
        "Profile"
    ]

    readonly property var navItems: [
        { index: 0, label: "Overview",                 icon: Qt.resolvedUrl("../assets/icons/overview.svg") },
        { index: 1, label: "Flow Visualization",       icon: Qt.resolvedUrl("../assets/icons/flow.svg") },
        { index: 2, label: "Validation",               icon: Qt.resolvedUrl("../assets/icons/validation.svg") },
        { index: 3, label: "Training and Comparison",  icon: Qt.resolvedUrl("../assets/icons/training.svg") },
        { index: 4, label: "Export",                   icon: Qt.resolvedUrl("../assets/icons/export.svg") },
        { index: 5, label: "AI Assistant",             icon: Qt.resolvedUrl("../assets/icons/assistant.svg") },
        { index: 6, label: "Live Monitoring",          icon: Qt.resolvedUrl("../assets/icons/monitoring.svg") },
        { index: 7, label: "Prediction",               icon: Qt.resolvedUrl("../assets/icons/prediction.svg") },
        { index: 8, label: "Alerts",                   icon: Qt.resolvedUrl("../assets/icons/alerts.svg") }
    ]

    readonly property var validationSample: AppState.sampleField(AppState.probeNormX, AppState.probeNormY)

    // Bundled open-licence fonts (SIL OFL) loaded via Qt.resolvedUrl; Theme falls back to Segoe UI
    FontLoader {
        id: fontSansLoader
        source: Qt.resolvedUrl("../assets/fonts/Inter.ttf")
        onStatusChanged: if (status === FontLoader.Ready) Theme.loadedFontSans = name
    }
    FontLoader {
        id: fontDisplayLoader
        source: Qt.resolvedUrl("../assets/fonts/PlayfairDisplay-Regular.ttf")
        onStatusChanged: if (status === FontLoader.Ready) Theme.loadedFontDisplay = name
    }
    FontLoader {
        id: fontDisplayItalicLoader
        source: Qt.resolvedUrl("../assets/fonts/PlayfairDisplay-Italic.ttf")
    }
    FontLoader {
        id: fontMonoLoader
        source: Qt.resolvedUrl("../assets/fonts/JetBrainsMono.ttf")
        onStatusChanged: if (status === FontLoader.Ready) Theme.loadedFontMono = name
    }

    onWidthChanged: Theme.windowWidth = width
    Component.onCompleted: {
        Theme.windowWidth = width
        Theme.glassSource = glassBgLayer
        refreshUnackedAlerts()
    }

    // Full-window abstract background (dark flowing purple/magenta/blue OR dreamy light sky/lavender/lilac with cross-fade)
    Item {
        id: glassBgLayer
        anchors.fill: parent
        clip: true

        Image {
            id: dashboardBgImageDark
            anchors.fill: parent
            source: Qt.resolvedUrl("../assets/backgrounds/dashboard_bg.png")
            fillMode: Image.PreserveAspectCrop
            smooth: true
            mipmap: true
            asynchronous: false
            opacity: Theme.isDark ? 1.0 : 0.0
            visible: opacity > 0.0
            Behavior on opacity { NumberAnimation { duration: Theme.durationNormal; easing.type: Theme.easingOut } }
        }

        Image {
            id: dashboardBgImageLight
            anchors.fill: parent
            source: Qt.resolvedUrl("../assets/backgrounds/light_bg.png")
            fillMode: Image.PreserveAspectCrop
            smooth: true
            mipmap: true
            asynchronous: false
            opacity: Theme.isDark ? 0.0 : 1.0
            visible: opacity > 0.0
            Behavior on opacity { NumberAnimation { duration: Theme.durationNormal; easing.type: Theme.easingOut } }
        }

        // Subtle overlay so text stays crisp in both dark and light themes
        Rectangle {
            anchors.fill: parent
            color: Theme.glassOverlay
        }
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        // LEFT SIDEBAR SLOT (fixed 86 px footprint so workspace never jumps when rail expands on hover)
        Item {
            id: sidebarSlot
            Layout.preferredWidth: 86
            Layout.minimumWidth: 86
            Layout.maximumWidth: 86
            Layout.fillHeight: true
            z: 50

            // Floating rounded glass rail (72 px collapsed, smoothly expands to 218 px on hover)
            Item {
                id: sidebar
                readonly property bool expanded: railHover.hovered
                x: 14
                y: 14
                width: expanded ? 218 : 72
                height: parent.height - 28

                Behavior on width {
                    NumberAnimation {
                        duration: Theme.reduceMotion ? 0 : 190
                        easing.type: Theme.easingOut
                    }
                }

                HoverHandler {
                    id: railHover
                }

                GlassPanel {
                    anchors.fill: parent
                    radius: Theme.isDark ? 24 : Theme.radiusCardScaled
                    fillColor: Theme.glassSidebarFill
                    borderColor: Theme.glassBorder
                    hovered: sidebar.expanded
                }

                // Thin white hairline along right edge in light mode
                Rectangle {
                    visible: !Theme.isDark
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.right: parent.right
                    anchors.topMargin: Theme.radiusCardScaled
                    anchors.bottomMargin: Theme.radiusCardScaled
                    width: 1
                    color: Theme.glassHighlight
                    opacity: 0.75
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    anchors.topMargin: root.isCompactHeight ? 12 : 16
                    anchors.bottomMargin: root.isCompactHeight ? 10 : 14
                    spacing: root.isCompactHeight ? 4 : 6

                    // Brand Header (Logo centered when collapsed, wordmark fades in on hover)
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 44
                        Layout.bottomMargin: root.isCompactHeight ? 4 : 10
                        spacing: sidebar.expanded ? 10 : 0

                        Item {
                            id: brandLogoWrap
                            Layout.fillWidth: !sidebar.expanded
                            Layout.preferredWidth: 36
                            Layout.preferredHeight: 36
                            Layout.alignment: Qt.AlignVCenter

                            Rectangle {
                                anchors.centerIn: parent
                                width: 42
                                height: 42
                                radius: 21
                                color: Theme.glowCyan
                                opacity: brandLogoMouse.containsMouse ? 0.85 : 0.0
                                Behavior on opacity {
                                    NumberAnimation { duration: Theme.durationNormal; easing.type: Theme.easingOut }
                                }
                            }

                            Image {
                                id: brandLogoMark
                                anchors.centerIn: parent
                                width: 32
                                height: 32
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
                                cursorShape: Qt.PointingHandCursor
                                onClicked: AppState.currentPage = 0
                            }
                        }

                        ColumnLayout {
                            visible: sidebar.expanded
                            Layout.fillWidth: true
                            spacing: 0
                            Text {
                                Layout.fillWidth: true
                                text: "AeroTwin"
                                color: Theme.textPrimary
                                font.family: Theme.isDark ? Theme.fontSans : Theme.fontDisplay
                                font.pixelSize: Theme.isDark ? 15 : 17
                                font.weight: Font.Bold
                                font.italic: !Theme.isDark
                                elide: Text.ElideRight
                            }
                            Text {
                                Layout.fillWidth: true
                                text: "PINN WORKBENCH"
                                color: Theme.textMuted
                                font.family: Theme.fontSans
                                font.pixelSize: 9
                                font.weight: Font.DemiBold
                                font.letterSpacing: 1.0
                                elide: Text.ElideRight
                            }
                        }
                    }

                    // Hairline separator below logo
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 1
                        Layout.leftMargin: 6
                        Layout.rightMargin: 6
                        Layout.bottomMargin: root.isCompactHeight ? 2 : 4
                        color: Theme.glassBorder
                        opacity: 0.65
                    }

                    // Navigation Buttons (scrollable if height is very small)
                    Flickable {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        contentWidth: width
                        contentHeight: navCol.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        interactive: contentHeight > height

                        ScrollBar.vertical: ScrollBar {
                            policy: ScrollBar.AsNeeded
                        }

                        ColumnLayout {
                            id: navCol
                            width: parent.width
                            spacing: root.isCompactHeight ? 3 : 5

                            Repeater {
                                model: root.navItems
                                delegate: SidebarButton {
                                    required property var modelData
                                    label: modelData.label
                                    iconSource: modelData.icon
                                    active: AppState.currentPage === modelData.index
                                    collapsed: !sidebar.expanded
                                    badgeCount: modelData.index === 8 ? root.unackedAlertCount : 0
                                    onClicked: AppState.currentPage = modelData.index
                                }
                            }
                        }
                    }

                    // Hairline separator above bottom utilities
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 1
                        Layout.leftMargin: 6
                        Layout.rightMargin: 6
                        color: Theme.glassBorder
                        opacity: 0.65
                    }

                    // Guided Tour Button (icon-only when collapsed, label when expanded)
                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 40

                        Rectangle {
                            anchors.fill: parent
                            radius: 13
                            color: tourBtnMouse.containsMouse ? Theme.glassFillElevated : "transparent"
                            border.width: tourBtnMouse.containsMouse ? 1 : 0
                            border.color: Theme.glassBorder
                            Behavior on color { ColorAnimation { duration: Theme.durationFast } }
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: sidebar.expanded ? 14 : 0
                            anchors.rightMargin: sidebar.expanded ? 12 : 0
                            spacing: sidebar.expanded ? 12 : 0

                            Item {
                                Layout.preferredWidth: sidebar.expanded ? 20 : parent.width
                                Layout.preferredHeight: 20
                                Layout.alignment: Qt.AlignVCenter

                                Canvas {
                                    anchors.centerIn: parent
                                    width: 18
                                    height: 18
                                    property bool dark: Theme.isDark
                                    onDarkChanged: requestPaint()
                                    Component.onCompleted: requestPaint()
                                    onPaint: {
                                        var ctx = getContext("2d")
                                        ctx.reset()
                                        ctx.strokeStyle = Theme.accentCyan
                                        ctx.lineWidth = 1.6
                                        ctx.beginPath()
                                        ctx.arc(9, 9, 7, 0, Math.PI * 2)
                                        ctx.stroke()
                                        ctx.beginPath()
                                        ctx.moveTo(6.2, 11.8)
                                        ctx.lineTo(8, 8)
                                        ctx.lineTo(11.8, 6.2)
                                        ctx.lineTo(10, 10)
                                        ctx.closePath()
                                        ctx.stroke()
                                    }
                                }
                            }

                            Text {
                                visible: sidebar.expanded
                                Layout.fillWidth: true
                                text: "Guided tour"
                                color: Theme.textPrimary
                                font.family: Theme.fontSans
                                font.pixelSize: 12
                                font.weight: Font.Medium
                                elide: Text.ElideRight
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

                        ToolTip {
                            visible: !sidebar.expanded && tourBtnMouse.containsMouse
                            delay: 180
                            x: parent.width + 12
                            y: (parent.height - height) / 2
                            padding: 8
                            contentItem: Text {
                                text: "Guided tour"
                                color: Theme.textPrimary
                                font.family: Theme.fontSans
                                font.pixelSize: 12
                            }
                            background: Rectangle {
                                color: Theme.tooltipBg
                                border.color: Theme.glassBorder
                                border.width: 1
                                radius: 8
                            }
                        }
                    }

                    // Bottom Profile / Status Icon
                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 40

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: sidebar.expanded ? 14 : 0
                            anchors.rightMargin: sidebar.expanded ? 12 : 0
                            spacing: sidebar.expanded ? 12 : 0

                            Item {
                                Layout.preferredWidth: sidebar.expanded ? 20 : parent.width
                                Layout.preferredHeight: 20
                                Layout.alignment: Qt.AlignVCenter

                                Image {
                                    id: profileRailIcon
                                    anchors.centerIn: parent
                                    width: 19
                                    height: 19
                                    source: Qt.resolvedUrl("../assets/icons/profile.svg")
                                    sourceSize: Qt.size(38, 38)
                                    fillMode: Image.PreserveAspectFit
                                    visible: false
                                }
                                MultiEffect {
                                    anchors.fill: profileRailIcon
                                    source: profileRailIcon
                                    colorization: 1.0
                                    colorizationColor: Theme.textSecondary
                                }
                                Rectangle {
                                    width: 7
                                    height: 7
                                    radius: 3.5
                                    color: Theme.statusGreen
                                    border.width: 1
                                    border.color: Theme.windowBg
                                    anchors.right: profileRailIcon.right
                                    anchors.bottom: profileRailIcon.bottom
                                    anchors.rightMargin: -2
                                    anchors.bottomMargin: -1
                                }
                            }

                            ColumnLayout {
                                visible: sidebar.expanded
                                Layout.fillWidth: true
                                spacing: 0
                                Text {
                                    Layout.fillWidth: true
                                    text: root.displayUserName
                                    color: Theme.textPrimary
                                    font.family: Theme.fontSans
                                    font.pixelSize: 12
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: "Model loaded"
                                    color: Theme.statusGreen
                                    font.family: Theme.fontSans
                                    font.pixelSize: 10
                                    elide: Text.ElideRight
                                }
                            }
                        }

                        MouseArea {
                            id: profileRailMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.ArrowCursor
                        }

                        ToolTip {
                            visible: !sidebar.expanded && profileRailMouse.containsMouse
                            delay: 180
                            x: parent.width + 12
                            y: (parent.height - height) / 2
                            padding: 8
                            contentItem: Text {
                                text: root.displayUserName + " · Model loaded"
                                color: Theme.textPrimary
                                font.family: Theme.fontSans
                                font.pixelSize: 12
                            }
                            background: Rectangle {
                                color: Theme.tooltipBg
                                border.color: Theme.glassBorder
                                border.width: 1
                                radius: 8
                            }
                        }
                    }
                }
            }
        }

        // RIGHT WORKSPACE AREA
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumWidth: 0
            spacing: 0

            // Top Glass Header Bar
            Item {
                id: topHeader
                Layout.fillWidth: true
                Layout.topMargin: root.isNarrowWidth ? 10 : 14
                Layout.leftMargin: root.isNarrowWidth ? 8 : 14
                Layout.rightMargin: root.isNarrowWidth ? 10 : 14
                Layout.preferredHeight: root.wrapHeaderControls ? 104 : 60
                Layout.minimumHeight: root.wrapHeaderControls ? 104 : 60
                z: 40

                GlassPanel {
                    anchors.fill: parent
                    radius: Theme.radiusCardScaled
                    fillColor: Theme.glassFill
                    borderColor: Theme.glassBorder
                }

                ColumnLayout {
                    id: topHeaderCol
                    anchors.fill: parent
                    spacing: 0

                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 60

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: root.isCompactWidth ? 16 : 20
                            anchors.rightMargin: root.isCompactWidth ? 12 : 16
                            spacing: root.isCompactWidth ? 8 : 12

                            // Page Title (elegant serif italic display face with light-mode purple-to-transparent underline)
                            Item {
                                Layout.preferredHeight: pageTitleText.implicitHeight + (Theme.isDark ? 0 : 6)
                                Layout.preferredWidth: pageTitleText.implicitWidth
                                Layout.minimumWidth: 70
                                Layout.maximumWidth: root.isCompactWidth ? 220 : 300
                                Layout.alignment: Qt.AlignVCenter

                                Text {
                                    id: pageTitleText
                                    anchors.left: parent.left
                                    anchors.top: parent.top
                                    width: parent.width
                                    text: root.pageTitles[AppState.currentPage]
                                    color: Theme.textPrimary
                                    font.family: Theme.fontDisplay
                                    font.pixelSize: Theme.typeTitle
                                    font.weight: Theme.weightTitle
                                    font.italic: true
                                    font.letterSpacing: Theme.spacingTitle
                                    elide: Text.ElideRight
                                }

                                Rectangle {
                                    visible: !Theme.isDark
                                    anchors.left: parent.left
                                    anchors.bottom: parent.bottom
                                    width: Math.min(parent.width, Math.max(48, parent.width * 0.65))
                                    height: 3
                                    radius: 1.5
                                    gradient: Gradient {
                                        orientation: Gradient.Horizontal
                                        GradientStop { position: 0.0; color: Theme.titleUnderlineStart }
                                        GradientStop { position: 1.0; color: "transparent" }
                                    }
                                }
                            }

                            // Search box (hidden on very narrow widths to keep row 1 overlap-free)
                            Rectangle {
                                id: searchBox
                                visible: !root.isNarrowWidth
                                Layout.preferredWidth: root.width < 1100 ? 150 : 220
                                Layout.preferredHeight: 34
                                Layout.alignment: Qt.AlignVCenter
                                radius: 17
                                color: Theme.glassFillInner
                                border.width: 1
                                border.color: searchInput.activeFocus ? Theme.accentCyan : Theme.glassBorder

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 12
                                    anchors.rightMargin: 10
                                    spacing: 8

                                    Item {
                                        Layout.preferredWidth: 14
                                        Layout.preferredHeight: 14
                                        Layout.alignment: Qt.AlignVCenter
                                        Image {
                                            id: searchIconImg
                                            anchors.fill: parent
                                            source: Qt.resolvedUrl("../assets/icons/search.svg")
                                            sourceSize: Qt.size(28, 28)
                                            visible: false
                                        }
                                        MultiEffect {
                                            anchors.fill: searchIconImg
                                            source: searchIconImg
                                            colorization: 1.0
                                            colorizationColor: searchInput.activeFocus ? Theme.accentCyan : Theme.textMuted
                                        }
                                    }

                                    TextInput {
                                        id: searchInput
                                        Layout.fillWidth: true
                                        verticalAlignment: TextInput.AlignVCenter
                                        color: Theme.textPrimary
                                        font.family: Theme.fontSans
                                        font.pixelSize: 12
                                        clip: true
                                        selectByMouse: true

                                        onTextChanged: {
                                            if (text.trim().length > 0 && !searchPopup.opened)
                                                searchPopup.open()
                                            else if (text.trim().length === 0)
                                                searchPopup.close()
                                        }

                                        Text {
                                            anchors.fill: parent
                                            verticalAlignment: Text.AlignVCenter
                                            text: "Search pages..."
                                            color: Theme.textMuted
                                            font.family: Theme.fontSans
                                            font.pixelSize: 12
                                            visible: searchInput.text.length === 0 && !searchInput.activeFocus
                                        }
                                    }

                                    Text {
                                        visible: searchInput.text.length > 0
                                        text: "×"
                                        color: Theme.textMuted
                                        font.pixelSize: 14
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                searchInput.text = ""
                                                searchPopup.close()
                                            }
                                        }
                                    }
                                }

                                Popup {
                                    id: searchPopup
                                    y: parent.height + 6
                                    width: Math.max(parent.width, 220)
                                    padding: 6

                                    background: Rectangle {
                                        color: Theme.tooltipBg
                                        border.width: 1
                                        border.color: Theme.glassBorder
                                        radius: 12
                                    }

                                    contentItem: Column {
                                        spacing: 2
                                        Repeater {
                                            model: {
                                                var q = searchInput.text.trim().toLowerCase()
                                                if (!q) return []
                                                var out = []
                                                for (var i = 0; i < root.navItems.length; i++) {
                                                    if (root.navItems[i].label.toLowerCase().indexOf(q) !== -1)
                                                        out.push(root.navItems[i])
                                                }
                                                return out
                                            }
                                            delegate: Rectangle {
                                                required property var modelData
                                                width: searchPopup.width - 12
                                                height: 32
                                                radius: 8
                                                color: srMouse.containsMouse ? Theme.navHoverBg : "transparent"

                                                RowLayout {
                                                    anchors.fill: parent
                                                    anchors.leftMargin: 10
                                                    anchors.rightMargin: 10
                                                    spacing: 8
                                                    Image {
                                                        id: srIcon
                                                        Layout.preferredWidth: 14
                                                        Layout.preferredHeight: 14
                                                        source: modelData.icon
                                                        sourceSize: Qt.size(28, 28)
                                                        visible: false
                                                    }
                                                    MultiEffect {
                                                        Layout.preferredWidth: 14
                                                        Layout.preferredHeight: 14
                                                        source: srIcon
                                                        colorization: 1.0
                                                        colorizationColor: Theme.accentCyan
                                                    }
                                                    Text {
                                                        Layout.fillWidth: true
                                                        text: modelData.label
                                                        color: Theme.textPrimary
                                                        font.family: Theme.fontSans
                                                        font.pixelSize: 12
                                                        elide: Text.ElideRight
                                                    }
                                                }

                                                MouseArea {
                                                    id: srMouse
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        AppState.currentPage = modelData.index
                                                        searchInput.text = ""
                                                        searchPopup.close()
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            Item {
                                Layout.fillWidth: true
                            }

                            // Page 5 (AI Assistant) Voice Toolbar Pill (inline on wide screens)
                            VoiceToolbarPill {
                                visible: AppState.currentPage === 5 && !root.wrapHeaderControls
                            }

                            // Page 1 (Flow Visualization) Field Mode Selector Pill (inline on wide screens)
                            FlowModePill {
                                visible: AppState.currentPage === 1 && !root.wrapHeaderControls
                            }

                            // Case Segmented Control: Kovasznay | Cylinder (wraps to row 2 when narrow)
                            Rectangle {
                                visible: !root.isNarrowWidth
                                Layout.preferredHeight: 32
                                Layout.preferredWidth: caseRow.implicitWidth + 8
                                Layout.alignment: Qt.AlignVCenter
                                radius: 16
                                color: Theme.glassFillInner
                                border.width: 1
                                border.color: Theme.glassBorder

                                Row {
                                    id: caseRow
                                    anchors.centerIn: parent
                                    spacing: 2

                                    Repeater {
                                        model: ["Kovasznay", "Cylinder"]
                                        delegate: Rectangle {
                                            id: caseChip
                                            required property string modelData
                                            height: 24
                                            implicitWidth: caseLbl.implicitWidth + 20
                                            radius: 12
                                            property bool isCur: AppState.selectedCase === caseChip.modelData
                                            color: isCur ? Theme.accentPurple : "transparent"

                                            Text {
                                                id: caseLbl
                                                anchors.centerIn: parent
                                                text: caseChip.modelData
                                                color: caseChip.isCur ? Theme.onAccentText : Theme.textSecondary
                                                font.family: Theme.fontSans
                                                font.pixelSize: 11
                                                font.weight: caseChip.isCur ? Font.DemiBold : Font.Medium
                                            }

                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: AppState.selectedCase = caseChip.modelData
                                            }
                                        }
                                    }
                                }
                            }

                            // Always-visible Microphone Status Indicator (red dot when mic is on)
                            Rectangle {
                                id: headerMicBtn
                                Layout.preferredWidth: 32
                                Layout.preferredHeight: 32
                                Layout.alignment: Qt.AlignVCenter
                                radius: 16
                                color: headerMicMouse.containsMouse ? Theme.glassFillElevated : Theme.glassFillInner
                                border.width: 1
                                border.color: root.aeroMicActive ? Theme.statusCriticalBorder : Theme.glassBorder

                                Canvas {
                                    anchors.centerIn: parent
                                    width: 14
                                    height: 14
                                    property bool activeMic: root.aeroMicActive
                                    property bool dark: Theme.isDark
                                    onActiveMicChanged: requestPaint()
                                    onDarkChanged: requestPaint()
                                    Component.onCompleted: requestPaint()
                                    onPaint: {
                                        var ctx = getContext("2d")
                                        ctx.reset()
                                        ctx.strokeStyle = activeMic ? Theme.statusCritical : Theme.textSecondary
                                        ctx.lineWidth = 1.4
                                        ctx.lineCap = "round"
                                        ctx.beginPath()
                                        ctx.roundedRect(5, 1.5, 4, 6.5, 2, 2)
                                        ctx.stroke()
                                        ctx.beginPath()
                                        ctx.arc(7, 6.5, 3.8, 0, Math.PI, false)
                                        ctx.stroke()
                                        ctx.beginPath()
                                        ctx.moveTo(7, 10.3); ctx.lineTo(7, 12.5)
                                        ctx.moveTo(4.8, 12.5); ctx.lineTo(9.2, 12.5)
                                        ctx.stroke()
                                    }
                                }

                                // Red indicator dot when mic is active
                                Rectangle {
                                    visible: root.aeroMicActive
                                    width: 8
                                    height: 8
                                    radius: 4
                                    color: Theme.statusCritical
                                    border.width: 1
                                    border.color: Theme.windowBg
                                    anchors.top: parent.top
                                    anchors.right: parent.right
                                    anchors.topMargin: -1
                                    anchors.rightMargin: -1

                                    SequentialAnimation on opacity {
                                        running: root.aeroMicActive && !Theme.reduceMotion
                                        loops: Animation.Infinite
                                        NumberAnimation { to: 0.35; duration: 600; easing.type: Easing.InOutSine }
                                        NumberAnimation { to: 1.0; duration: 600; easing.type: Easing.InOutSine }
                                    }
                                }

                                MouseArea {
                                    id: headerMicMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: AppState.currentPage = 5
                                }

                                ToolTip.visible: headerMicMouse.containsMouse
                                ToolTip.delay: 250
                                ToolTip.text: root.aeroMicActive ? "Aero mic active — open AI Assistant" : "Open Aero AI Assistant"
                            }

                            // Alerts Bell Button with live unacknowledged badge
                            Rectangle {
                                id: bellBtn
                                Layout.preferredWidth: 34
                                Layout.preferredHeight: 34
                                Layout.alignment: Qt.AlignVCenter
                                radius: 17
                                color: bellMouse.containsMouse ? Theme.glassFillElevated : Theme.glassFillInner
                                border.width: 1
                                border.color: root.unackedAlertCount > 0 ? Theme.statusCriticalBorder : Theme.glassBorder

                                Image {
                                    id: bellIconImg
                                    anchors.centerIn: parent
                                    width: 16
                                    height: 16
                                    source: Qt.resolvedUrl("../assets/icons/bell.svg")
                                    sourceSize: Qt.size(32, 32)
                                    visible: false
                                }
                                MultiEffect {
                                    anchors.fill: bellIconImg
                                    source: bellIconImg
                                    colorization: 1.0
                                    colorizationColor: root.unackedAlertCount > 0 ? Theme.statusCritical : Theme.textSecondary
                                }

                                // Numeric badge for unacknowledged alerts
                                Rectangle {
                                    visible: root.unackedAlertCount > 0
                                    height: 16
                                    width: Math.max(16, badgeTxt.implicitWidth + 6)
                                    radius: 8
                                    color: Theme.isDark ? Theme.statusCritical : Theme.bellBadgePink
                                    border.width: 1
                                    border.color: Theme.isDark ? Theme.windowBg : Theme.onAccentText
                                    anchors.top: parent.top
                                    anchors.right: parent.right
                                    anchors.topMargin: -3
                                    anchors.rightMargin: -4

                                    Text {
                                        id: badgeTxt
                                        anchors.centerIn: parent
                                        text: root.unackedAlertCount > 99 ? "99+" : String(root.unackedAlertCount)
                                        color: "#FFFFFF"
                                        font.family: Theme.fontSans
                                        font.pixelSize: 9
                                        font.weight: Font.Bold
                                    }
                                }

                                MouseArea {
                                    id: bellMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: AppState.currentPage = 8
                                }

                                ToolTip.visible: bellMouse.containsMouse
                                ToolTip.delay: 250
                                ToolTip.text: root.unackedAlertCount > 0
                                    ? (root.unackedAlertCount + " unacknowledged alert(s) — open Alerts")
                                    : "Alerts (all clear)"
                            }

                            // Reduce motion Toggle Button
                            Rectangle {
                                id: motionToggleBtn
                                Layout.preferredWidth: 32
                                Layout.preferredHeight: 32
                                Layout.alignment: Qt.AlignVCenter
                                radius: 16
                                color: motionBtnMouse.containsMouse ? Theme.glassFillElevated : (Theme.reduceMotion ? Theme.accentPurpleSoft : Theme.glassFillInner)
                                border.width: 1
                                border.color: Theme.reduceMotion ? Theme.accentCyan : Theme.glassBorder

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
                                            ctx.beginPath()
                                            ctx.moveTo(6, 4.5); ctx.lineTo(6, 11.5)
                                            ctx.moveTo(10, 4.5); ctx.lineTo(10, 11.5)
                                            ctx.stroke()
                                        } else {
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
                                Layout.preferredWidth: 32
                                Layout.preferredHeight: 32
                                Layout.alignment: Qt.AlignVCenter
                                radius: 16
                                color: themeBtnMouse.containsMouse ? Theme.glassFillElevated : Theme.glassFillInner
                                border.width: 1
                                border.color: Theme.glassBorder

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
                                Layout.preferredWidth: 32
                                Layout.preferredHeight: 32
                                Layout.alignment: Qt.AlignVCenter
                                radius: 16
                                color: helpBtnMouse.containsMouse ? Theme.glassFillElevated : Theme.glassFillInner
                                border.width: 1
                                border.color: Theme.glassBorder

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

                            // Profile Chip (clickable -> opens ProfilePage at index 9)
                            Rectangle {
                                id: profileChip
                                Layout.preferredHeight: 34
                                Layout.preferredWidth: profileRow.implicitWidth + 14
                                Layout.alignment: Qt.AlignVCenter
                                radius: 17
                                color: (AppState.currentPage === 9 || profileChipMouse.containsMouse)
                                    ? Theme.glassFillElevated
                                    : Theme.glassFillInner
                                border.width: 1
                                border.color: AppState.currentPage === 9 ? Theme.accentPrimary : Theme.glassBorder
                                scale: (profileChipMouse.pressed && !Theme.reduceMotion) ? 0.96 : 1.0
                                Behavior on scale { NumberAnimation { duration: Theme.durationFast; easing.type: Theme.easingOut } }
                                Behavior on color { ColorAnimation { duration: Theme.durationFast } }

                                RowLayout {
                                    id: profileRow
                                    anchors.centerIn: parent
                                    spacing: 8

                                    Rectangle {
                                        Layout.preferredWidth: 24
                                        Layout.preferredHeight: 24
                                        radius: 12
                                        color: Theme.isDark ? root.displayUserColor : Theme.profileGradStart

                                        Rectangle {
                                            visible: !Theme.isDark
                                            anchors.fill: parent
                                            radius: parent.radius
                                            gradient: Gradient {
                                                orientation: Gradient.Horizontal
                                                GradientStop { position: 0.0; color: Theme.profileGradStart }
                                                GradientStop { position: 1.0; color: Theme.profileGradEnd }
                                            }
                                        }

                                        Text {
                                            anchors.centerIn: parent
                                            text: root.displayUserInitials
                                            color: Theme.onAccentText
                                            font.family: Theme.fontSans
                                            font.pixelSize: 10
                                            font.weight: Font.Bold
                                        }
                                    }

                                    Text {
                                        visible: root.width >= 1060
                                        text: root.displayUserName
                                        color: Theme.textPrimary
                                        font.family: Theme.fontSans
                                        font.pixelSize: 12
                                        font.weight: Font.Medium
                                        elide: Text.ElideRight
                                        Layout.maximumWidth: 110
                                    }
                                }

                                MouseArea {
                                    id: profileChipMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: AppState.currentPage = 9
                                }

                                ToolTip.visible: profileChipMouse.containsMouse
                                ToolTip.delay: 250
                                ToolTip.text: "Open profile (" + root.displayUserName + ")"
                            }
                        }
                    }

                    // Secondary compact row for contextual pills on narrow windows
                    Item {
                        visible: root.wrapHeaderControls
                        Layout.fillWidth: true
                        Layout.preferredHeight: root.wrapHeaderControls ? 42 : 0

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: root.isNarrowWidth ? 12 : Theme.spaceLg
                            anchors.rightMargin: root.isNarrowWidth ? 12 : Theme.spaceLg
                            anchors.bottomMargin: 6
                            spacing: Theme.spaceSm

                            VoiceToolbarPill {
                                visible: AppState.currentPage === 5
                            }

                            FlowModePill {
                                visible: AppState.currentPage === 1
                            }

                            // Compact Case Segmented Control on row 2 when narrow
                            Rectangle {
                                visible: root.isNarrowWidth
                                Layout.preferredHeight: 30
                                Layout.preferredWidth: narrowCaseRow.implicitWidth + 8
                                Layout.alignment: Qt.AlignVCenter
                                radius: 15
                                color: Theme.glassFillInner
                                border.width: 1
                                border.color: Theme.glassBorder

                                Row {
                                    id: narrowCaseRow
                                    anchors.centerIn: parent
                                    spacing: 2
                                    Repeater {
                                        model: ["Kovasznay", "Cylinder"]
                                        delegate: Rectangle {
                                            id: nCaseChip
                                            required property string modelData
                                            height: 22
                                            implicitWidth: nCaseLbl.implicitWidth + 16
                                            radius: 11
                                            property bool isCur: AppState.selectedCase === nCaseChip.modelData
                                            color: isCur ? Theme.accentPurple : "transparent"
                                            Text {
                                                id: nCaseLbl
                                                anchors.centerIn: parent
                                                text: nCaseChip.modelData
                                                color: nCaseChip.isCur ? Theme.onAccentText : Theme.textSecondary
                                                font.family: Theme.fontSans
                                                font.pixelSize: 11
                                                font.weight: nCaseChip.isCur ? Font.DemiBold : Font.Medium
                                            }
                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: AppState.selectedCase = nCaseChip.modelData
                                            }
                                        }
                                    }
                                }
                            }

                            Item { Layout.fillWidth: true }
                        }
                    }
                }
            }

            // StackLayout holding the 10 Pages with calm fade-in + slide-up on switch
            StackLayout {
                id: pageStack
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumWidth: 0
                Layout.minimumHeight: 0
                Layout.margins: Theme.pageMargin
                clip: true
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
                ProfilePage {}
            }
        }
    }

    // GUIDED TOUR OVERLAY
    TourOverlay {
        active: AppState.tourActive
        currentStep: AppState.tourStep
        sidebarWidth: sidebar.width + 14
        headerHeight: topHeader.height + 14

        onStepChanged: function(pageIdx) {
            AppState.tourStep = currentStep
            AppState.currentPage = pageIdx
        }

        onClosed: {
            AppState.tourActive = false
        }
    }
}
