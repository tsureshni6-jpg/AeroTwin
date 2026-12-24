import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import ".."
import "../components"

Item {
    id: page

    property bool ready: typeof alertManager !== "undefined" && alertManager !== null
    property real warnLimit: (typeof limits !== "undefined" && limits) ? limits.warning : 75
    property real critLimit: (typeof limits !== "undefined" && limits) ? limits.critical : 90
    property string bannerText: ""
    property string bannerLevel: "warning"
    readonly property color dangerColor: Theme.statusCritical

    function levelColor(level) { return level === "critical" ? Theme.statusCritical : Theme.statusWarning }

    function countLevel(level) {
        if (!ready) return 0
        var h = alertManager.history
        var n = 0
        for (var i = 0; i < h.length; i++)
            if (h[i].level === level && !h[i].acknowledged) n++
        return n
    }

    Connections {
        target: page.ready ? alertManager : null
        function onAlertRaised(alert) {
            page.bannerLevel = alert.level
            page.bannerText = alert.level.toUpperCase() + ": " + alert.blade + " reached " + alert.value + " \u00B0C"
            bannerTimer.restart()
        }
    }

    Timer { id: bannerTimer; interval: 4000; onTriggered: page.bannerText = "" }

    ScrollView {
        id: alertsScroll
        anchors.fill: parent
        contentWidth: availableWidth
        bottomPadding: 24
        clip: true
        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
        ScrollBar.vertical: ScrollBar {
            id: alertsVBar
            policy: ScrollBar.AsNeeded
            implicitWidth: 6
            padding: 0
            background: Item {}
            contentItem: Rectangle {
                radius: 3
                color: alertsVBar.pressed ? Theme.accentPrimary
                     : (alertsVBar.hovered ? Theme.textMuted
                     : (Theme.isDark ? Qt.rgba(1, 1, 1, 0.25) : Qt.rgba(20 / 255.0, 35 / 255.0, 63 / 255.0, 0.22)))
                opacity: (alertsVBar.active || alertsVBar.hovered || alertsVBar.pressed) ? 0.95 : 0.45
                Behavior on opacity { NumberAnimation { duration: Theme.durationFast } }
            }
        }

    ColumnLayout {
        width: alertsScroll.availableWidth
        height: Math.max(implicitHeight, alertsScroll.availableHeight)
        spacing: 16

        // pop-up banner with slide-down animation & soft red glow on critical alerts
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: page.bannerText !== "" ? 44 : 0
            visible: page.bannerText !== ""
            radius: Theme.radiusMd
            color: Qt.rgba(page.levelColor(page.bannerLevel).r, page.levelColor(page.bannerLevel).g,
                           page.levelColor(page.bannerLevel).b, 0.18)
            border.width: 1
            border.color: page.levelColor(page.bannerLevel)
            opacity: page.bannerText !== "" ? 1.0 : 0.0

            Behavior on opacity { NumberAnimation { duration: Theme.durationNormal; easing.type: Theme.easingOut } }

            transform: Translate {
                y: (page.bannerText !== "" || Theme.reduceMotion) ? 0 : -18
                Behavior on y { NumberAnimation { duration: Theme.durationNormal; easing.type: Theme.easingOut } }
            }

            // Soft pulsing outer glow for critical banner alerts (respects Theme.reduceMotion)
            Rectangle {
                z: -1
                anchors.fill: parent
                anchors.margins: -3
                radius: Theme.radiusMd + 3
                color: "transparent"
                border.width: 2
                border.color: Theme.statusCriticalGlow
                visible: page.bannerLevel === "critical" && page.bannerText !== ""
                opacity: Theme.reduceMotion ? 0.85 : 0.45

                SequentialAnimation on opacity {
                    running: page.bannerLevel === "critical" && page.bannerText !== "" && !Theme.reduceMotion
                    loops: Animation.Infinite
                    NumberAnimation { to: 1.0; duration: 600; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 0.25; duration: 600; easing.type: Easing.InOutSine }
                }
            }

            Text {
                anchors.centerIn: parent
                text: "\u26A0  " + page.bannerText
                color: page.levelColor(page.bannerLevel)
                font.family: Theme.fontSans
                font.pixelSize: 14
                font.weight: Font.Bold
            }
        }

        // count cards
        GridLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            columns: alertsScroll.availableWidth < 680 ? 1 : 3
            columnSpacing: 16
            rowSpacing: 12

            Repeater {
                model: [
                    { title: "ACTIVE WARNINGS", level: "warning" },
                    { title: "ACTIVE CRITICAL", level: "critical" }
                ]
                delegate: Item {
                    id: countCard
                    property int targetCount: page.countLevel(modelData.level)
                    property real shownCount: targetCount
                    Behavior on shownCount { NumberAnimation { duration: Theme.durationNormal; easing.type: Theme.easingOut } }

                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    Layout.preferredWidth: 1
                    Layout.preferredHeight: 92

                    GlassPanel {
                        anchors.fill: parent
                        radius: 20
                        borderColor: (modelData.level === "critical" && countCard.targetCount > 0) ? Theme.statusCritical : Theme.glassBorder
                        shadowColor: (modelData.level === "critical" && countCard.targetCount > 0) ? Theme.statusCriticalGlow : Theme.glassShadow
                    }

                    // Soft pulsing glow when active critical alerts exist
                    Rectangle {
                        z: -1
                        anchors.fill: parent
                        anchors.margins: -4
                        radius: 24
                        color: "transparent"
                        border.width: 2
                        border.color: Theme.statusCriticalGlow
                        visible: modelData.level === "critical" && countCard.targetCount > 0
                        opacity: Theme.reduceMotion ? 0.85 : 0.4

                        SequentialAnimation on opacity {
                            running: modelData.level === "critical" && countCard.targetCount > 0 && !Theme.reduceMotion
                            loops: Animation.Infinite
                            NumberAnimation { to: 1.0; duration: 650; easing.type: Easing.InOutSine }
                            NumberAnimation { to: 0.25; duration: 650; easing.type: Easing.InOutSine }
                        }
                    }

                    Column {
                        anchors.fill: parent
                        anchors.margins: 16
                        spacing: 4
                        Text {
                            text: modelData.title
                            color: Theme.textMuted
                            font.family: Theme.fontSans
                            font.pixelSize: Theme.typeLabel
                            font.weight: Theme.weightLabel
                            font.letterSpacing: Theme.spacingLabel
                        }
                        Text {
                            text: Math.round(countCard.shownCount)
                            color: page.levelColor(modelData.level)
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.typeDisplay
                            font.weight: Theme.weightValue
                        }
                    }
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                Layout.preferredWidth: 1
                Layout.preferredHeight: 92

                GlassPanel {
                    anchors.fill: parent
                    radius: 20
                }
                Column {
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 4
                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        text: "LIMITS (DEMO PLACEHOLDERS)"
                        color: Theme.accentAmber
                        font.family: Theme.fontSans
                        font.pixelSize: 11
                        font.weight: Font.Bold
                        font.letterSpacing: 1.1
                    }
                        Text {
                            text: "Warning " + page.warnLimit + " \u00B0C"
                            color: Theme.textPrimary
                            font.family: Theme.fontSans
                            font.pixelSize: 13
                        }
                        Text {
                            text: "Critical " + page.critLimit + " \u00B0C"
                            color: Theme.textPrimary
                            font.family: Theme.fontSans
                            font.pixelSize: 13
                        }
                }
            }
        }

        // history table
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumWidth: 0
            Layout.minimumHeight: Math.max(220, list.contentHeight + 104)
            implicitHeight: Math.max(220, list.contentHeight + 104)

            GlassPanel {
                anchors.fill: parent
                radius: 20
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 8

                Text {
                    text: "ALERT HISTORY"
                    color: Theme.textMuted
                    font.family: Theme.fontSans
                    font.pixelSize: Theme.typeLabel
                    font.weight: Theme.weightLabel
                    font.letterSpacing: Theme.spacingLabel
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Repeater {
                        model: ["Time", "Blade", "Value", "Level", ""]
                        delegate: Text {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            Layout.preferredWidth: index === 4 ? 120 : 100
                            elide: Text.ElideRight
                            text: modelData
                            color: Theme.textSecondary
                            font.family: Theme.fontSans
                            font.pixelSize: 12
                            font.weight: Font.Bold
                        }
                    }
                }

                Rectangle { Layout.fillWidth: true; height: 1; color: Theme.cardBorder }

                ListView {
                    id: list
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: Math.max(120, contentHeight)
                    interactive: false
                    clip: true
                    spacing: 4
                    model: page.ready ? alertManager.history : []

                    Text {
                        anchors.centerIn: parent
                        visible: list.count === 0
                        text: "No alerts yet"
                        color: Theme.textMuted
                        font.family: Theme.fontSans
                        font.pixelSize: 13
                    }

                    delegate: Item {
                        width: ListView.view ? ListView.view.width : list.width
                        height: 36
                        opacity: modelData.acknowledged ? 0.5 : 1.0

                        RowLayout {
                            anchors.fill: parent
                            spacing: 8

                            Text { Layout.fillWidth: true; Layout.minimumWidth: 0; Layout.preferredWidth: 100; elide: Text.ElideRight; text: modelData.time
                                   color: Theme.textPrimary; font.family: Theme.fontMono; font.pixelSize: 12 }
                            Text { Layout.fillWidth: true; Layout.minimumWidth: 0; Layout.preferredWidth: 100; elide: Text.ElideRight; text: modelData.blade
                                   color: Theme.textPrimary; font.family: Theme.fontSans; font.pixelSize: 12 }
                            Text { Layout.fillWidth: true; Layout.minimumWidth: 0; Layout.preferredWidth: 100; elide: Text.ElideRight; text: modelData.value.toFixed(1) + " \u00B0C"
                                   color: Theme.textPrimary; font.family: Theme.fontMono; font.pixelSize: 12 }
                            Text { Layout.fillWidth: true; Layout.minimumWidth: 0; Layout.preferredWidth: 100; elide: Text.ElideRight; text: modelData.level.toUpperCase()
                                   color: page.levelColor(modelData.level); font.family: Theme.fontSans
                                   font.pixelSize: 12; font.weight: Font.Bold }

                            Item {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 70
                                Layout.preferredWidth: 120
                                Layout.preferredHeight: 28
                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: Math.min(110, parent.width)
                                    height: 26
                                    radius: 13
                                    color: modelData.acknowledged ? "transparent" : (ackMouse.containsMouse ? Qt.lighter(Theme.accentSecondary, 1.08) : Theme.accentPurple)
                                    border.width: modelData.acknowledged ? 1 : 0
                                    border.color: Theme.glassBorder
                                    scale: (ackMouse.pressed && !modelData.acknowledged && !Theme.reduceMotion) ? 0.94 : 1.0
                                    Behavior on scale { NumberAnimation { duration: Theme.durationFast; easing.type: Theme.easingOut } }
                                    Behavior on color { ColorAnimation { duration: Theme.durationFast } }
                                    Text {
                                        anchors.centerIn: parent
                                        text: modelData.acknowledged ? "Acknowledged" : "Acknowledge"
                                        color: modelData.acknowledged ? Theme.textMuted : "#FFFFFF"
                                        font.family: Theme.fontSans
                                        font.pixelSize: 11
                                        font.weight: Font.Bold
                                    }
                                    MouseArea {
                                        id: ackMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        enabled: !modelData.acknowledged
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: alertManager.acknowledge(modelData.id)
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
}

