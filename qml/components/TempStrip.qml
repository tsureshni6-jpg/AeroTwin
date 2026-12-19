import QtQuick
import QtQuick.Layouts

// A row of TempCards. Add it to any page with:  TempStrip { Layout.fillWidth: true }
ColumnLayout {
    id: strip
    spacing: 10

    readonly property bool hasFeed: typeof tempFeed !== "undefined"
    readonly property real warn: hasFeed ? tempFeed.warnLimit : 75
    readonly property real danger: hasFeed ? tempFeed.dangerLimit : 90

    ListModel { id: blades }                                // filled below, updated every second

    Component.onCompleted: {
        var names = hasFeed ? tempFeed.names : ["Blade 01", "Blade 02", "Blade 03", "Blade 04"]
        for (var i = 0; i < names.length; ++i)
            blades.append({ name: names[i], temp: 0 })
    }

    Connections {
        target: strip.hasFeed ? tempFeed : null
        function onReading(index, value) { blades.setProperty(index, "temp", value) }
    }

    Text {
        text: "LIVE BLADE TEMPERATURES"
        color: "#E8C879"; font.pixelSize: 12; font.bold: true; font.letterSpacing: 1.5
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: 14
        Repeater {
            model: blades
            TempCard {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                bladeName: model.name
                temperature: model.temp
                warnLimit: strip.warn
                dangerLimit: strip.danger
            }
        }
    }
}

