import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import ".."
import "../components"

ScrollView {
    id: exportScroll
    contentWidth: availableWidth
    clip: true
    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

GridLayout {
    id: exportPage
    width: exportScroll.availableWidth
    height: Math.max(implicitHeight, exportScroll.height)
    columns: exportScroll.availableWidth < 820 ? 1 : 2
    columnSpacing: 16
    rowSpacing: 16

    property var fieldItems: [
        { key: "x",     desc: "Streamwise" },
        { key: "y",     desc: "Cross-stream" },
        { key: "u",     desc: "Velocity x" },
        { key: "v",     desc: "Velocity y" },
        { key: "p",     desc: "Pressure" },
        { key: "error", desc: "Abs |u - u*|" }
    ]
    property var fieldChecked: [true, true, true, true, true, true]

    property var reportSections: [
        "Include flow & error plots",
        "Include validation metrics",
        "Include AI summary"
    ]
    property var sectionChecked: [true, true, true]

    property string csvStatusMsg: ""
    property bool pdfGenerating: false
    property real pdfProgress: 1.0
    property string pdfStatusMsg: "Ready to compile dossier"

    readonly property int activeFieldCount: {
        var c = 0
        for (var i = 0; i < fieldChecked.length; i++) if (fieldChecked[i]) c++
        return c
    }

    readonly property int activeSectionCount: {
        var c = 0
        for (var i = 0; i < sectionChecked.length; i++) if (sectionChecked[i]) c++
        return c
    }

    function toggleField(idx) {
        var next = fieldChecked.slice()
        next[idx] = !next[idx]
        fieldChecked = next
        csvStatusMsg = ""
    }

    function toggleSection(idx) {
        var next = sectionChecked.slice()
        next[idx] = !next[idx]
        sectionChecked = next
    }

    Timer {
        id: pdfTimer
        interval: 60
        repeat: true
        onTriggered: {
            exportPage.pdfProgress = Math.min(1.0, exportPage.pdfProgress + 0.08)
            if (exportPage.pdfProgress >= 1.0) {
                stop()
                exportPage.pdfGenerating = false
                exportPage.pdfStatusMsg = "Dossier compiled: aerotwin_" + AppState.selectedCase.toLowerCase() + "_report.pdf"
            }
        }
    }

    // LEFT CARD: CSV EXPORT
    StatCard {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        Layout.preferredWidth: exportPage.columns === 1 ? -1 : 55
        Layout.fillHeight: exportPage.columns === 2
        Layout.minimumHeight: 380
        title: "CSV EXPORT"
        tooltipText: "Export predicted and analytical collocation fields as a comma-separated dataset."
        rightLabel: (AppState.isCylinder ? "24,576 rows · " : "16,384 rows · ")
                    + ((exportPage.activeFieldCount * (AppState.isCylinder ? 0.42 : 0.3)).toFixed(1)) + " MB"
        rightLabelColor: Theme.accentAmber

        bodyContent: ColumnLayout {
            anchors.fill: parent
            spacing: 14

            Text {
                Layout.fillWidth: true
                text: "Structured Field Dataset"
                color: Theme.textPrimary
                font.family: Theme.fontSans
                font.pixelSize: 18
                font.weight: Font.Bold
            }

            Text {
                Layout.fillWidth: true
                text: "Select the simulation case and physical quantities to include in the exported CSV dataset for external post-processing."
                color: Theme.textSecondary
                font.family: Theme.fontSans
                font.pixelSize: 13
                lineHeight: 1.4
                wrapMode: Text.WordWrap
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 6

                Text {
                    text: "CASE SELECTOR"
                    color: Theme.textMuted
                    font.family: Theme.fontSans
                    font.pixelSize: 10
                    font.weight: Font.Bold
                    font.letterSpacing: 0.6
                }

                Rectangle {
                    id: caseSelectorBox
                    Layout.fillWidth: true
                    Layout.preferredHeight: 40
                    radius: 8
                    color: Theme.inputBg
                    border.width: 1
                    border.color: casePopup.opened ? Theme.accentPurple : Theme.inputBorder

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14

                        Text {
                            Layout.fillWidth: true
                            text: AppState.isCylinder
                                ? "Cylinder Wake (Re = 100.0 · 24,576 pts)"
                                : "Kovasznay Flow (Re = 40.0 · 16,384 pts)"
                            color: Theme.textPrimary
                            font.family: Theme.fontMono
                            font.pixelSize: 12
                            elide: Text.ElideRight
                        }

                        Text {
                            text: "▾"
                            color: Theme.textSecondary
                            font.pixelSize: 12
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: casePopup.opened ? casePopup.close() : casePopup.open()
                    }

                    Popup {
                        id: casePopup
                        y: parent.height + 4
                        width: parent.width
                        padding: 4

                        background: Rectangle {
                            color: Theme.tooltipBg
                            border.width: 1
                            border.color: Theme.tooltipBorder
                            radius: 8
                        }

                        contentItem: Column {
                            spacing: 2
                            Repeater {
                                model: [
                                    { key: "Kovasznay", label: "Kovasznay Flow (Re = 40.0 · 16,384 pts)" },
                                    { key: "Cylinder",  label: "Cylinder Wake (Re = 100.0 · 24,576 pts)" }
                                ]
                                delegate: Rectangle {
                                    width: casePopup.width - 8
                                    height: 34
                                    radius: 6
                                    color: optHover.containsMouse ? Theme.navHoverBg : "transparent"

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        anchors.left: parent.left
                                        anchors.leftMargin: 10
                                        text: modelData.label
                                        color: AppState.selectedCase === modelData.key ? Theme.accentCyan : Theme.textPrimary
                                        font.family: Theme.fontMono
                                        font.pixelSize: 12
                                    }

                                    MouseArea {
                                        id: optHover
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            AppState.selectedCase = modelData.key
                                            casePopup.close()
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    text: "INCLUDED FIELDS"
                    color: Theme.textMuted
                    font.family: Theme.fontSans
                    font.pixelSize: 10
                    font.weight: Font.Bold
                    font.letterSpacing: 0.6
                }

                GridLayout {
                    Layout.fillWidth: true
                    columns: exportScroll.availableWidth < 500 ? 2 : 3
                    columnSpacing: 10
                    rowSpacing: 10

                    Repeater {
                        model: exportPage.fieldItems
                        delegate: Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 54
                            radius: 9
                            property bool isOn: exportPage.fieldChecked[index]
                            color: isOn ? Theme.cardBgInner : "transparent"
                            border.width: 1
                            border.color: isOn ? Theme.cardBorderHover : Theme.cardBorder

                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 10

                                Rectangle {
                                    width: 16
                                    height: 16
                                    radius: 8
                                    color: isOn ? Theme.accentPurple : "transparent"
                                    border.width: 1.3
                                    border.color: isOn ? Theme.accentPurple : Theme.textMuted

                                    Text {
                                        visible: isOn
                                        anchors.centerIn: parent
                                        text: "✓"
                                        color: "#FFFFFF"
                                        font.pixelSize: 10
                                        font.weight: Font.Bold
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1
                                    Text {
                                        text: modelData.key
                                        color: Theme.textPrimary
                                        font.family: Theme.fontMono
                                        font.pixelSize: 12
                                        font.weight: Font.Bold
                                    }
                                    Text {
                                        text: modelData.desc
                                        color: Theme.textMuted
                                        font.family: Theme.fontSans
                                        font.pixelSize: 11
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: exportPage.toggleField(index)
                            }
                        }
                    }
                }
            }

            Item { Layout.fillHeight: true }

            // Download CSV Button
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 42
                radius: 9
                color: csvBtnMouse.containsMouse ? Theme.cardBgElevated : Theme.cardBgInner
                border.width: 1
                border.color: csvBtnMouse.containsMouse ? Theme.accentCyan : Theme.cardBorderHover

                Row {
                    anchors.centerIn: parent
                    spacing: 8
                    Text {
                        text: "↓"
                        color: Theme.accentCyan
                        font.pixelSize: 14
                        font.weight: Font.Bold
                    }
                    Text {
                        text: "Download CSV"
                        color: Theme.textPrimary
                        font.family: Theme.fontSans
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                    }
                }

                MouseArea {
                    id: csvBtnMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        exportPage.csvStatusMsg = "Exported " + exportPage.activeFieldCount + " fields to "
                            + (AppState.isCylinder ? "cylinder_fields_v3.csv" : "kovasnay_fields_v3.csv")
                    }
                }
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: exportPage.csvStatusMsg.length > 0
                    ? exportPage.csvStatusMsg
                    : ("Output: " + (AppState.isCylinder ? "cylinder_fields_v3.csv" : "kovasnay_fields_v3.csv"))
                color: exportPage.csvStatusMsg.length > 0 ? Theme.statusGreen : Theme.textMuted
                font.family: Theme.fontMono
                font.pixelSize: 11
            }
        }
    }

    // RIGHT CARD: ONE-CLICK PDF REPORT
    StatCard {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        Layout.preferredWidth: exportPage.columns === 1 ? -1 : 45
        Layout.fillHeight: exportPage.columns === 2
        Layout.minimumHeight: 360
        title: "ONE-CLICK PDF REPORT"
        tooltipText: "Compile an A4 LaTeX-formatted verification dossier with plots, metrics, and AI diagnostics."
        rightLabel: "A4 · LaTeX Layout"
        rightLabelColor: Theme.accentCyan

        bodyContent: ColumnLayout {
            anchors.fill: parent
            spacing: 16

            // Inner Preview & Report Sections Card
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 170
                radius: 10
                color: Theme.cardBgInner
                border.width: 1
                border.color: Theme.cardBorder

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 18

                    // Mini A4 Preview Card
                    Rectangle {
                        Layout.preferredWidth: 96
                        Layout.fillHeight: true
                        radius: 7
                        color: Theme.isDark ? Theme.exportPaperDark : Theme.exportPaperLight
                        border.width: 1
                        border.color: Theme.cardBorderHover

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 8

                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    text: "AeroTwin"
                                    color: Theme.textPrimary
                                    font.family: Theme.fontSans
                                    font.pixelSize: 10
                                    font.weight: Font.Bold
                                }
                                Item { Layout.fillWidth: true }
                                Rectangle {
                                    width: 5
                                    height: 5
                                    radius: 2.5
                                    color: Theme.statusGreen
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 42
                                radius: 4
                                gradient: Gradient {
                                    orientation: Gradient.Horizontal
                                    GradientStop { position: 0.0; color: "#5B4AE8" }
                                    GradientStop { position: 0.5; color: "#4D8FB8" }
                                    GradientStop { position: 1.0; color: "#7DD3C0" }
                                }
                            }

                            Row {
                                Layout.fillWidth: true
                                spacing: 6
                                Rectangle { width: 34; height: 8; radius: 3; color: Theme.cardBorder }
                                Rectangle { width: 34; height: 8; radius: 3; color: Theme.cardBorder }
                            }

                            Rectangle { Layout.fillWidth: true; height: 5; radius: 2.5; color: Theme.cardBorder }
                            Rectangle { width: 52; height: 5; radius: 2.5; color: Theme.cardBorder }
                        }
                    }

                    // Report Sections Checkboxes
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 12

                        Text {
                            text: "REPORT SECTIONS"
                            color: Theme.textMuted
                            font.family: Theme.fontSans
                            font.pixelSize: 10
                            font.weight: Font.Bold
                            font.letterSpacing: 0.6
                        }

                        Repeater {
                            model: exportPage.reportSections
                            delegate: Item {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 24
                                property bool isSecOn: exportPage.sectionChecked[index]

                                RowLayout {
                                    anchors.fill: parent
                                    spacing: 10

                                    Rectangle {
                                        width: 16
                                        height: 16
                                        radius: 8
                                        color: isSecOn ? Theme.accentPurple : "transparent"
                                        border.width: 1.3
                                        border.color: isSecOn ? Theme.accentPurple : Theme.textMuted

                                        Text {
                                            visible: isSecOn
                                            anchors.centerIn: parent
                                            text: "✓"
                                            color: "#FFFFFF"
                                            font.pixelSize: 10
                                            font.weight: Font.Bold
                                        }
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData
                                        color: Theme.textPrimary
                                        font.family: Theme.fontSans
                                        font.pixelSize: 13
                                        elide: Text.ElideRight
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: exportPage.toggleSection(index)
                                }
                            }
                        }

                        Item { Layout.fillHeight: true }
                    }
                }
            }

            Item { Layout.fillHeight: true }

            // Readiness & Progress Bar
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: exportPage.pdfStatusMsg
                        color: exportPage.pdfGenerating ? Theme.accentAmber : Theme.textSecondary
                        font.family: Theme.fontSans
                        font.pixelSize: 12
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: Math.round(exportPage.pdfProgress * 100) + "%"
                        color: Theme.accentCyan
                        font.family: Theme.fontMono
                        font.pixelSize: 11
                        font.weight: Font.Bold
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 5
                    radius: 2.5
                    color: Theme.cardBgInner

                    Rectangle {
                        width: parent.width * exportPage.pdfProgress
                        height: parent.height
                        radius: 2.5
                        color: Theme.accentPurple
                    }
                }
            }

            // Generate PDF Button
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 42
                radius: 9
                color: pdfMouse.containsMouse ? Theme.accentPurpleHover : Theme.accentPurple

                Row {
                    anchors.centerIn: parent
                    spacing: 8
                    Text {
                        text: "▤"
                        color: "#FFFFFF"
                        font.pixelSize: 13
                    }
                    Text {
                        text: exportPage.pdfGenerating ? "Compiling PDF..." : "Generate PDF report"
                        color: "#FFFFFF"
                        font.family: Theme.fontSans
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                    }
                }

                MouseArea {
                    id: pdfMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (!exportPage.pdfGenerating) {
                            exportPage.pdfProgress = 0.08
                            exportPage.pdfGenerating = true
                            exportPage.pdfStatusMsg = "Compiling " + exportPage.activeSectionCount + " sections via LaTeX..."
                            pdfTimer.start()
                        }
                    }
                }
            }
        }
    }
}
}
