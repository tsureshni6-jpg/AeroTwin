import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtGraphs
import ".."

Item {
    id: page
    readonly property bool hasFeed: (typeof tempFeed !== "undefined" && tempFeed !== null)
    property int blade: 0
    property real warn: hasFeed ? tempFeed.warnLimit : 75
    property real danger: hasFeed ? tempFeed.dangerLimit : 90
    property real startEpoch: hasFeed ? tempFeed.startEpoch : Date.now() / 1000
    property real latest: 0
    property real shownLatest: latest
    Behavior on shownLatest { NumberAnimation { duration: Theme.durationSlow; easing.type: Theme.easingOut } }
    readonly property color dangerColor: Theme.isDark ? "#FF4D6D" : "#B91C1C"
    readonly property color warnColor: Theme.isDark ? "#FFC247" : "#B45309"
    readonly property color normalColor: Theme.isDark ? "#22D39B" : Theme.statusGreen
    readonly property color seriesColor: Theme.isDark ? "#6FD8FF" : Theme.accentCyan
    readonly property color statusColor:
        latest >= danger ? dangerColor : (latest >= warn ? warnColor : normalColor)

    function secondsNow() { return Date.now() / 1000 - startEpoch }

    function loadHistory() { // fill the line with what we already know
        line.clear()
        if (!hasFeed) return
        var h = tempFeed.history(blade)
        for (var i = 0; i < h.length; ++i) line.append(h[i][0], h[i][1])
        if (h.length > 0) latest = h[h.length - 1][1]
    }
    onBladeChanged: loadHistory()
    Component.onCompleted: loadHistory()


    Connections {           // one new point every update
        target: page.hasFeed ? tempFeed : null
        function onReading(index, value) {
            if (index !== page.blade) return
            var t = page.secondsNow()
            page.latest = value
            line.append(t, value)
            while (line.count > 0 && line.at(0).x < t - 70) line.remove(0)
        }
    }
    Timer {                 // slides the 60 second window smoothly
        interval: 33
        repeat: true
        running: page.visible
        onTriggered: {
            var t = page.secondsNow()
            xAxis.max = t
            xAxis.min = t - 60
            warnLine.replace(0, xAxis.min, page.warn)
            warnLine.replace(1, xAxis.max, page.warn)
            dangerLine.replace(0, xAxis.min, page.danger)
            dangerLine.replace(1, xAxis.max, page.danger)
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 28
        spacing: 16

        RowLayout {
            Layout.fillWidth: true
            ColumnLayout {
            spacing: 2
            RowLayout {
                spacing: 10
                Text {
                    text: "Live Monitoring"
                    color: Theme.textPrimary
                    font.family: Theme.fontDisplay
                    font.pixelSize: 30
                    font.bold: true
                }
                Rectangle {
                    width: 10
                    height: 10
                    radius: 5
                    color: page.normalColor
                    Layout.alignment: Qt.AlignVCenter
                    opacity: Theme.reduceMotion ? 1.0 : 0.9

                    SequentialAnimation on opacity {
                        running: !Theme.reduceMotion && page.visible
                        loops: Animation.Infinite
                        NumberAnimation { to: 0.28; duration: 700; easing.type: Theme.easingOut }
                        NumberAnimation { to: 1.0; duration: 700; easing.type: Theme.easingOut }
                    }
                }
                Text {
                    text: "LIVE"
                    color: page.normalColor
                    font.family: Theme.fontSans
                    font.pixelSize: Theme.typeCaption
                    font.weight: Font.Bold
                    font.letterSpacing: 1.1
                    Layout.alignment: Qt.AlignVCenter
                }
            }
            Text {
                text: "Blade temperature, last 60 seconds"
                color: Theme.textSecondary
                font.pixelSize: 13
            }
        }
        Item { Layout.fillWidth: true }
        Text { text: "Blade"; color: Theme.textSecondary; font.pixelSize: 13 }
        ComboBox {
                model: page.hasFeed ? tempFeed.names : ["Blade_01"]
                onActivated: page.blade = currentIndex
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 14
            Rectangle {
                Layout.preferredWidth: 220
                implicitHeight: 90
                radius: 14
                color: Theme.isDark ? "#14FFFFFF" : Theme.cardBg
                border.color: page.statusColor

                Column {
                    anchors.centerIn: parent
                    Text {
                        text: page.shownLatest.toFixed(1) + " \u00B0C"
                        color: page.statusColor
                        font.family: Theme.fontDisplay
                        font.pixelSize: 30
                        font.bold: true
                    }
                    Text {
                        text: page.latest >= page.danger ? "DANGER"
                        : (page.latest >= page.warn ? "HIGH" : "NORMAL")
                        color: page.statusColor
                        font.pixelSize: 12
                        font.bold: true
                    }
                }
            }
            Text {
                text: "Yellow line = warning limit (" + page.warn + " \u00B0C)\n"
                    + "Red line = danger limit (" + page.danger + " \u00B0C)\n"
                    + "Horizontal axis = seconds since the app started"
                color: Theme.textSecondary
                font.pixelSize: 12
            }
        }
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: 18
            color: Theme.isDark ? "#0DFFFFFF" : Theme.cardBg
            border.color: Theme.isDark ? "#26FFFFFF" : Theme.cardBorder

            GraphsView {
                anchors.fill: parent
                anchors.margins: 12
                axisX: ValueAxis {
                    id: xAxis
                    min: -60
                    max: 0
                    tickInterval: 10
                    labelDecimals: 0
                }
                axisY: ValueAxis {
                    id: yAxis
                    min: 40
                    max: 110
                    tickInterval: 10
                    labelDecimals: 0
                }
                theme: GraphsTheme {
                    colorScheme: Theme.isDark ? GraphsTheme.ColorScheme.Dark : GraphsTheme.ColorScheme.Light
                    seriesColors: [page.seriesColor, page.warnColor, page.dangerColor]
                    grid.mainColor: Theme.isDark ? "#33FFFFFF" : Theme.cardBorder
                    grid.subColor: Theme.isDark ? "#14FFFFFF" : Theme.cardBgInner
                    axisX.labelTextColor: Theme.textSecondary
                    axisY.labelTextColor: Theme.textSecondary
                }
                LineSeries { id: line; width: 3; color: page.seriesColor }
                LineSeries {
                    id: warnLine
                    width: 2
                    color: page.warnColor
                    XYPoint { x: 0; y: 75 }
                    XYPoint { x: 60; y: 75 }
                }
                LineSeries {
                    id: dangerLine
                    width: 2
                    color: page.dangerColor
                    XYPoint { x: 0; y: 90 }
                    XYPoint { x: 60; y: 90 }
                }
            }
        }
    }
}
