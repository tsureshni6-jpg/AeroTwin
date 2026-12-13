
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: root

    visible: true
    width: 1400
    height: 850
    minimumWidth: 950
    minimumHeight: 600

    title: "AeroTwin | Turbine Intelligence System"
    color: "#0B1220"

    RowLayout {
        anchors.fill: parent
        spacing: 0

        // LEFT SIDEBAR
        Rectangle {
            Layout.preferredWidth: 235
            Layout.fillHeight: true
            color: "#111C2E"

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 22
                spacing: 18

                Text {
                    text: "AEROTWIN"
                    color: "#00D9FF"
                    font.pixelSize: 25
                    font.bold: true
                }

                Text {
                    text: "TURBINE INTELLIGENCE"
                    color: "#8292A8"
                    font.pixelSize: 10
                }

                Item {
                    Layout.preferredHeight: 20
                }

                Repeater {
                    model: [
                        "Overview",
                        "3D Turbine View",
                        "Live Monitoring",
                        "Temperature Analysis",
                        "Predictions",
                        "Early Warnings"
                    ]

                    delegate: Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 45
                        radius: 7
                        color: mouseArea.containsMouse
                               ? "#1E293B" : "transparent"

                        Text {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            verticalAlignment: Text.AlignVCenter
                            text: modelData
                            color: "#AAB8CC"
                            font.pixelSize: 14
                        }

                        MouseArea {
                            id: mouseArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                        }
                    }
                }

                Item {
                    Layout.fillHeight: true
                }

                Text {
                    text: "● SYSTEM ONLINE"
                    color: "#22C55E"
                    font.bold: true
                    font.pixelSize: 12
                }
            }
        }

        // MAIN CONTENT
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.margins: 30
            spacing: 18

            RowLayout {
                Layout.fillWidth: true

                Text {
                    text: "Turbine Overview"
                    color: "#E2E8F0"
                    font.pixelSize: 28
                    font.bold: true
                }

                Item {
                    Layout.fillWidth: true
                }

                Text {
                    text: "● DEMO MODE"
                    color: "#FBBF24"
                    font.pixelSize: 12
                    font.bold: true
                }
            }

            Text {
                text: "Monitor turbine performance and thermal behaviour"
                color: "#8292A8"
                font.pixelSize: 13
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 4
                columnSpacing: 14

                Repeater {
                    model: [
                        ["AVERAGE TEMPERATURE", "--- °C"],
                        ["MAXIMUM TEMPERATURE", "--- °C"],
                        ["BLADE STATUS", "Not connected"],
                        ["SYSTEM HEALTH", "Standby"]
                    ]

                    delegate: Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 125
                        color: "#162235"
                        radius: 10
                        border.color: "#26364D"

                        Column {
                            anchors.fill: parent
                            anchors.margins: 15
                            spacing: 13

                            Text {
                                text: modelData[0]
                                color: "#8292A8"
                                font.pixelSize: 10
                            }

                            Text {
                                text: modelData[1]
                                color: "#00D9FF"
                                font.pixelSize: 20
                                font.bold: true
                            }
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                color: "#101B2B"
                radius: 12
                border.color: "#26364D"

                Column {
                    anchors.centerIn: parent
                    spacing: 15

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "3D TURBINE ENVIRONMENT"
                        color: "#00D9FF"
                        font.pixelSize: 17
                        font.bold: true
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "3D TURBINE VIEW WILL BE INTEGRATED HERE"
                        color: "#8292A8"
                        font.pixelSize: 13
                    }
                }
            }
        }
    }
}
