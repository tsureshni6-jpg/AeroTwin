import QtQuick
import QtQuick.Layouts
import ".."

Item {
    id: toast

    implicitWidth: Math.min(310, Math.max(240, contentRow.implicitWidth + 32))
    implicitHeight: 68

    property string greetingTitle: ""
    property string greetingSubtitle: ""
    property bool _dismissed: false
    property real slideOffset: Theme.reduceMotion ? 0 : 48

    opacity: 0
    visible: opacity > 0.01

    function resolveUserName() {
        var raw = ""
        if (typeof currentUser !== "undefined" && currentUser !== null && String(currentUser).trim().length > 0) {
            raw = String(currentUser).trim()
        } else if (typeof userProfile !== "undefined" && userProfile !== null && userProfile.displayName) {
            raw = String(userProfile.displayName).trim()
        }
        if (raw.indexOf("@") !== -1) {
            raw = raw.split("@")[0]
        }
        raw = raw.replace(/[._-]+/g, " ").trim()
        if (raw.length === 0) return "Operator"
        return raw.charAt(0).toUpperCase() + raw.slice(1)
    }

    function pickGreeting() {
        var name = resolveUserName()
        var hr = new Date().getHours()
        var tod = hr < 12 ? "morning" : (hr < 17 ? "afternoon" : "evening")
        var options = [
            { title: "Hey " + name + "!", sub: "Welcome back to AeroTwin." },
            { title: "Hi " + name + "!", sub: "I'm Aero, your AI assistant." },
            { title: "Hello " + name + "!", sub: "Ready to monitor your turbine performance?" },
            { title: "Good " + tod + ", " + name + "!", sub: "AeroTwin systems are live and ready." }
        ]
        var idx = Math.floor(Math.random() * options.length)
        greetingTitle = options[idx].title
        greetingSubtitle = options[idx].sub
    }

    function showOnce() {
        if (AppState.welcomeShown || _dismissed) return
        AppState.welcomeShown = true
        pickGreeting()
        if (Theme.reduceMotion) {
            slideOffset = 0
            opacity = 1
        } else {
            slideOffset = 48
            opacity = 0
            enterAnim.restart()
        }
        autoHideTimer.restart()
    }

    function dismiss() {
        if (_dismissed) return
        _dismissed = true
        autoHideTimer.stop()
        if (Theme.reduceMotion) {
            opacity = 0
        } else {
            exitAnim.restart()
        }
    }

    Component.onCompleted: {
        if (!AppState.welcomeShown) {
            startDelay.restart()
        }
    }

    Timer {
        id: startDelay
        interval: 260
        repeat: false
        onTriggered: toast.showOnce()
    }

    Timer {
        id: autoHideTimer
        interval: 6000
        repeat: false
        onTriggered: toast.dismiss()
    }

    ParallelAnimation {
        id: enterAnim
        NumberAnimation {
            target: toast
            property: "opacity"
            to: 1.0
            duration: 300
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: toast
            property: "slideOffset"
            to: 0
            duration: 300
            easing.type: Easing.OutCubic
        }
    }

    ParallelAnimation {
        id: exitAnim
        NumberAnimation {
            target: toast
            property: "opacity"
            to: 0.0
            duration: 300
            easing.type: Easing.InCubic
        }
        NumberAnimation {
            target: toast
            property: "slideOffset"
            to: 48
            duration: 300
            easing.type: Easing.InCubic
        }
    }

    transform: Translate { x: toast.slideOffset }

    // Frosted glass card (radius 20, soft shadow)
    GlassPanel {
        anchors.fill: parent
        radius: 20
        fillColor: Theme.isDark ? Qt.rgba(0.08, 0.11, 0.26, 0.86) : Qt.rgba(1, 1, 1, 0.72)
        borderColor: Theme.glassBorder
        shadowColor: Theme.glassShadow
    }

    RowLayout {
        id: contentRow
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        spacing: 10

        // Small friendly robot avatar matching AeroCompanion
        Item {
            Layout.preferredWidth: 42
            Layout.preferredHeight: 42
            Layout.alignment: Qt.AlignVCenter

            Rectangle {
                anchors.fill: parent
                radius: 21
                color: Theme.isDark ? Qt.rgba(0.13, 0.83, 0.93, 0.14) : Qt.rgba(0.64, 0.80, 0.98, 0.35)
                border.width: 1
                border.color: Theme.isDark ? Qt.rgba(0.13, 0.83, 0.93, 0.35) : Qt.rgba(1, 1, 1, 0.75)
            }

            // Antenna
            Rectangle {
                width: 2
                height: 6
                radius: 1
                color: "#7CC4FA"
                anchors.horizontalCenter: parent.horizontalCenter
                y: 4
            }
            Rectangle {
                width: 5
                height: 5
                radius: 2.5
                color: "#22D3EE"
                anchors.horizontalCenter: parent.horizontalCenter
                y: 2
            }

            // Ears
            Rectangle { width: 4; height: 10; radius: 2; x: 6; y: 16; color: "#38BDF8" }
            Rectangle { width: 4; height: 10; radius: 2; x: 32; y: 16; color: "#38BDF8" }

            // Head
            Rectangle {
                width: 26
                height: 21
                radius: 9
                anchors.horizontalCenter: parent.horizontalCenter
                y: 10
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "#FFFFFF" }
                    GradientStop { position: 1.0; color: "#B8DBFF" }
                }
                border.width: 1
                border.color: "#FFFFFF"

                // Dark glossy visor
                Rectangle {
                    width: 20
                    height: 12
                    radius: 5
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: 1
                    color: "#0F1D3D"

                    Row {
                        anchors.centerIn: parent
                        spacing: 5
                        Rectangle { width: 4; height: 5; radius: 2; color: "#22D3EE" }
                        Rectangle { width: 4; height: 5; radius: 2; color: "#22D3EE" }
                    }
                }
            }

            // Small shoulders
            Rectangle {
                width: 20
                height: 8
                radius: 4
                anchors.horizontalCenter: parent.horizontalCenter
                y: 30
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "#E6F2FF" }
                    GradientStop { position: 1.0; color: "#7CC4FA" }
                }
            }
        }

        // Greeting lines
        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 2

            Text {
                Layout.fillWidth: true
                text: toast.greetingTitle
                color: Theme.textPrimary
                font.family: Theme.fontSans
                font.pixelSize: 13
                font.weight: Font.Bold
                elide: Text.ElideRight
            }

            Text {
                Layout.fillWidth: true
                text: toast.greetingSubtitle
                color: Theme.textSecondary
                font.family: Theme.fontSans
                font.pixelSize: 11
                font.weight: Font.Normal
                wrapMode: Text.WordWrap
                maximumLineCount: 2
            }
        }

        // Close button (×)
        Rectangle {
            Layout.preferredWidth: 24
            Layout.preferredHeight: 24
            Layout.alignment: Qt.AlignTop | Qt.AlignRight
            Layout.topMargin: 6
            radius: 12
            color: closeMouse.containsMouse
                ? (Theme.isDark ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(0.08, 0.14, 0.25, 0.09))
                : "transparent"

            Text {
                anchors.centerIn: parent
                text: "\u00D7"
                color: closeMouse.containsMouse ? Theme.textPrimary : Theme.textSecondary
                font.family: Theme.fontSans
                font.pixelSize: 15
                font.weight: Font.Medium
            }

            MouseArea {
                id: closeMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: toast.dismiss()
            }
        }
    }
}
