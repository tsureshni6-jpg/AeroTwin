import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtGraphs

Item {
    id: page
    readonly property bool hasFeed: typeof tempFeed !== "undefined"
    property int blade: 0
    property real warn: hasFeed ? tempFeed.warnLimit : 75
    property real danger: hasFeed ? tempFeed.dangerLimit : 90
    property real startEpoch: hasFeed ? tempFeed.startEpoch : Date.now() / 1000
    property real latest: 0
    readonly property color statusColor:
        latest >= danger ? "#FF4D6D" : (latest >= warn ? "#FFC247" : "#22D39B")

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
            Text {
                text: "Live Monitoring"
                color: "#FFFFFF"
                font.pixelSize: 30
                font.bold: true
            }
            Text {
                text: "Blade temperature, last 60 seconds"
                color: "#9AA6D6"
                font.pixelSize: 13
            }
        }
        Item { Layout.fillWidth: true }
        Text { text: "Blade"; color: "#9AA6D6"; font.pixelSize: 13 }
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
                color: "#14FFFFFF"
                border.color: page.statusColor

                Column {
                    anchors.centerIn: parent
                    Text {
                        text: page.latest.toFixed(1) + " \u00B0C"
                        color: page.statusColor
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
                color: "#9AA6D6"
                font.pixelSize: 12
            }
        }
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: 18
            color: "#0DFFFFFF"
            border.color: "#26FFFFFF"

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
                    colorScheme: GraphsTheme.ColorScheme.Dark
                    seriesColors: ["#6FD8FF", "#FFC247", "#FF4D6D"]
                    grid.mainColor: "#33FFFFFF"
                    grid.subColor: "#14FFFFFF"
                    axisX.labelTextColor: "#9AA6D6"
                    axisY.labelTextColor: "#9AA6D6"
                }
                LineSeries { id: line; width: 3; color: "#6FD8FF" }
                LineSeries {
                    id: warnLine
                    width: 2
                    color: "#FFC247"
                    XYPoint { x: 0; y: 75 }
                    XYPoint { x: 60; y: 75 }
                }
                LineSeries {
                    id: dangerLine
                    width: 2
                    color: "#FF4D6D"
                    XYPoint { x: 0; y: 90 }
                    XYPoint { x: 60; y: 90 }
                }
            }
        }
    }
}