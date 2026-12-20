
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: strip
    spacing: 10

    readonly property bool hasFeed: typeof tempFeed !== "undefined"
    readonly property real warn: hasFeed ? tempFeed.warnLimit : 75
    readonly property real danger: hasFeed ? tempFeed.dangerLimit : 90

    ListModel {
        id: blades
    }

    Component.onCompleted: {
        var names = hasFeed
            ? tempFeed.names
            : ["Blade_01", "Blade_02", "Blade_03", "Blade_04"]

        var count = Math.min(4, names.length)

        for (var i = 0; i < count; ++i)
            blades.append({ name: names[i], temp: 0 })
    }

    Connections {
        target: strip.hasFeed ? tempFeed : null

        function onReading(index, value) {
            if (index < blades.count)
                blades.setProperty(index, "temp", value)
        }
    }

    Text {
        text: "LIVE BLADE TEMPERATURES"
        color: "#E8C879"
        font.pixelSize: 12
        font.bold: true
        font.letterSpacing: 1.5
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
