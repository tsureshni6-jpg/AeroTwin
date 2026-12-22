import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import ".."

Item {
    id: page

    property bool ready: typeof alertManager !== "undefined" && alertManager !== null
    property real warnLimit: (typeof limits !== "undefined" && limits) ? limits.warning : 75
    property real critLimit: (typeof limits !== "undefined" && limits) ? limits.critical : 90
    property string bannerText: ""
    property string bannerLevel: "warning"
    readonly property color dangerColor: Theme.isDark ? "#EF4444" : "#B91C1C"

    function levelColor(level) { return level === "critical" ? dangerColor : Theme.accentAmber }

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
            page.bannerText = alert.level.toUpperCase() + ": " + alert.blade + " reached " + alert.value + " Â°C"
            bannerTimer.restart()
        }
    }

    Timer { id: bannerTimer; interval: 4000; onTriggered: page.bannerText = "" }

    ColumnLayout {
        anchors.fill: parent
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

            // Soft red outer glow for critical banner alerts
            Rectangle {
                z: -1
                anchors.fill: parent
                anchors.margins: -3
                radius: Theme.radiusMd + 3
                color: "transparent"
                border.width: 2
                border.color: Theme.glowRed
                visible: page.bannerLevel === "critical" && page.bannerText !== ""
            }

            Text {
                anchors.centerIn: parent
                text: "âš   " + page.bannerText
                color: page.levelColor(page.bannerLevel)
                font.family: Theme.fontSans
                font.pixelSize: 14
                font.weight: Font.Bold
            }
        }

        // count cards
        RowLayout {
            Layout.fillWidth: true
            spacing: 16

            Repeater {
                model: [
                    { title: "ACTIVE WARNINGS", level: "warning" },
                    { title: "ACTIVE CRITICAL", level: "critical" }
                ]
                delegate: Rectangle {
                    id: countCard
                    property int targetCount: page.countLevel(modelData.level)
                    property real shownCount: targetCount
                    Behavior on shownCount { NumberAnimation { duration: Theme.durationNormal; easing.type: Theme.easingOut } }

                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.preferredHeight: 92
                    radius: Theme.radiusMd
                    color: Theme.cardBgInner
                    border.width: 1
                    border.color: (modelData.level === "critical" && targetCount > 0) ? page.dangerColor : Theme.cardBorder

                    // Soft red glow when active critical alerts exist
                    Rectangle {
                        z: -1
                        anchors.fill: parent
                        anchors.margins: -3
                        radius: Theme.radiusMd + 3
                        color: "transparent"
                        border.width: 2
                        border.color: Theme.glowRed
                        visible: modelData.level === "critical" && countCard.targetCount > 0
                    }

                    Column {
                        anchors.fill: parent
                        anchors.margins: 16
                        spacing: 4
                        Text {
                            text: modelData.title
                            color: Theme.textMuted
                            font.family: Theme.fontSans
                            font.pixelSize: 11
                            font.weight: Font.Bold
                            font.letterSpacing: 1.1
                        }
                        Text {
                            text: Math.round(countCard.shownCount)
                            color: page.levelColor(modelData.level)
                            font.family: Theme.fontDisplay
                            font.pixelSize: 32
                            font.weight: Font.Bold
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.preferredHeight: 92
                radius: 12
                color: Theme.cardBgInner
                border.width: 1
                border.color: Theme.cardBorder
                Column {
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 4
                    Text {
                        text: "LIMITS (DEMO PLACEHOLDERS)"
                        color: Theme.accentAmber
                        font.family: Theme.fontSans
                        font.pixelSize: 11
                        font.weight: Font.Bold
                        font.letterSpacing: 1.1
                    }
                    Text {
                        text: "Warning " + page.warnLimit + " Â°C"
                        color: Theme.textPrimary
                        font.family: Theme.fontSans
                        font.pixelSize: 13
                    }
                    Text {
                        text: "Critical " + page.critLimit + " Â°C"
                        color: Theme.textPrimary
                        font.family: Theme.fontSans
                        font.pixelSize: 13
                    }
                }
            }
        }

        // history table
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: 12
            color: Theme.cardBgInner
            border.width: 1
            border.color: Theme.cardBorder

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 8

                Text {
                    text: "ALERT HISTORY"
                    color: Theme.textMuted
                    font.family: Theme.fontSans
                    font.pixelSize: 11
                    font.weight: Font.Bold
                    font.letterSpacing: 1.1
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Repeater {
                        model: ["Time", "Blade", "Value", "Level", ""]
                        delegate: Text {
                            Layout.fillWidth: true
                            Layout.preferredWidth: index === 4 ? 1.2 : 1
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

                    delegate: RowLayout {
                        width: list.width
                        height: 36
                        spacing: 8
                        opacity: modelData.acknowledged ? 0.5 : 1.0

                        Text { Layout.fillWidth: true; Layout.preferredWidth: 1; text: modelData.time
                               color: Theme.textPrimary; font.family: Theme.fontMono; font.pixelSize: 12 }
                        Text { Layout.fillWidth: true; Layout.preferredWidth: 1; text: modelData.blade
                               color: Theme.textPrimary; font.family: Theme.fontSans; font.pixelSize: 12 }
                        Text { Layout.fillWidth: true; Layout.preferredWidth: 1; text: modelData.value.toFixed(1) + " Â°C"
                               color: Theme.textPrimary; font.family: Theme.fontMono; font.pixelSize: 12 }
                        Text { Layout.fillWidth: true; Layout.preferredWidth: 1; text: modelData.level.toUpperCase()
                               color: page.levelColor(modelData.level); font.family: Theme.fontSans
                               font.pixelSize: 12; font.weight: Font.Bold }

                        Item {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1.2
                            Layout.preferredHeight: 28
                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 110
                                height: 26
                                radius: 13
                                color: modelData.acknowledged ? "transparent" : Theme.accentPurple
                                border.width: modelData.acknowledged ? 1 : 0
                                border.color: Theme.cardBorder
                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.acknowledged ? "Acknowledged" : "Acknowledge"
                                    color: modelData.acknowledged ? Theme.textMuted : "#FFFFFF"
                                    font.family: Theme.fontSans
                                    font.pixelSize: 11
                                    font.weight: Font.Bold
                                }
                                MouseArea {
                                    anchors.fill: parent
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

