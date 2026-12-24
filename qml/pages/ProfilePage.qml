import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import ".."
import "../components"

ScrollView {
    id: profilePage
    contentWidth: availableWidth
    clip: true
    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

    readonly property bool hasProfile: (typeof userProfile !== "undefined" && userProfile !== null)
    readonly property var colorSwatches: [
        "#7C3AED", // Royal Violet
        "#22D3EE", // Electric Cyan
        "#EC4899", // Magenta
        "#2DD4BF", // Teal
        "#3B82F6", // Soft Blue
        "#F59E0B", // Amber
        "#FB7185", // Hot Pink
        "#10B981"  // Emerald
    ]
    readonly property var roleOptions: [
        "Operator",
        "Researcher",
        "Engineer",
        "Lead Analyst",
        "Admin"
    ]

    property string draftName: hasProfile ? userProfile.displayName : "Operator"
    property string draftRole: hasProfile ? userProfile.role : "Operator"
    property string draftColor: hasProfile ? userProfile.avatarColor : "#7C3AED"
    property string statusMsg: ""
    property bool statusOk: true

    readonly property string draftInitials: {
        var cleaned = (draftName || "").replace(/[._-]+/g, " ").trim()
        var parts = cleaned.split(/\s+/).filter(function(p) { return p.length > 0 })
        if (parts.length >= 2)
            return (parts[0][0] + parts[1][0]).toUpperCase()
        if (parts.length === 1)
            return parts[0].slice(0, 2).toUpperCase()
        return "OP"
    }

    function syncFromBackend() {
        if (!hasProfile) return
        draftName = userProfile.displayName
        draftRole = userProfile.role
        draftColor = userProfile.avatarColor
        var rIdx = roleOptions.indexOf(draftRole)
        if (rIdx >= 0) roleCombo.currentIndex = rIdx
    }

    Component.onCompleted: syncFromBackend()
    onVisibleChanged: if (visible) { syncFromBackend(); statusMsg = "" }

    Connections {
        target: profilePage.hasProfile ? userProfile : null
        function onProfileChanged() { profilePage.syncFromBackend() }
        function onSaved(ok, msg) {
            profilePage.statusOk = ok
            profilePage.statusMsg = msg
            statusTimer.restart()
        }
    }

    Timer {
        id: statusTimer
        interval: 3000
        onTriggered: profilePage.statusMsg = ""
    }

    ColumnLayout {
        width: profilePage.availableWidth
        spacing: 18

        // Profile Summary Hero Card
        Item {
            Layout.fillWidth: true
            implicitHeight: heroRow.implicitHeight + 48

            GlassPanel {
                anchors.fill: parent
                radius: 22
            }

            RowLayout {
                id: heroRow
                anchors.fill: parent
                anchors.margins: 24
                spacing: 22

                // Large Avatar Circle with Initials
                Rectangle {
                    Layout.preferredWidth: 84
                    Layout.preferredHeight: 84
                    Layout.alignment: Qt.AlignVCenter
                    radius: 42
                    color: profilePage.draftColor
                    border.width: 2
                    border.color: Theme.glassHighlight

                    Behavior on color { ColorAnimation { duration: Theme.durationFast } }

                    Text {
                        anchors.centerIn: parent
                        text: profilePage.draftInitials
                        color: "#FFFFFF"
                        font.family: Theme.fontDisplay
                        font.pixelSize: 28
                        font.weight: Font.Bold
                        font.italic: true
                    }
                }

                // Identity Info
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    spacing: 5

                    Flow {
                        Layout.fillWidth: true
                        spacing: 10

                        Text {
                            width: Math.min(implicitWidth, Math.max(80, parent.width - roleBadge.width - 14))
                            text: profilePage.draftName.trim().length > 0 ? profilePage.draftName.trim() : "Operator"
                            color: Theme.textPrimary
                            font.family: Theme.fontDisplay
                            font.pixelSize: Theme.typeDisplay
                            font.weight: Theme.weightDisplay
                            font.italic: true
                            elide: Text.ElideRight
                        }

                        Rectangle {
                            id: roleBadge
                            height: 24
                            implicitWidth: roleBadgeTxt.implicitWidth + 20
                            radius: 12
                            color: Theme.statusNormalBg
                            border.width: 1
                            border.color: Theme.statusNormalBorder

                            Text {
                                id: roleBadgeTxt
                                anchors.centerIn: parent
                                text: profilePage.draftRole.toUpperCase()
                                color: Theme.statusNormal
                                font.family: Theme.fontSans
                                font.pixelSize: Theme.typeLabel
                                font.weight: Theme.weightLabel
                                font.letterSpacing: Theme.spacingLabel
                            }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: profilePage.hasProfile ? userProfile.username : (typeof currentUser !== "undefined" ? String(currentUser) : "guest@aerotwin.local")
                        color: Theme.textSecondary
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.typeBody
                        elide: Text.ElideRight
                    }

                    Flow {
                        Layout.fillWidth: true
                        Layout.topMargin: 6
                        spacing: 24

                        ColumnLayout {
                            spacing: 2
                            Text {
                                text: "CREATED"
                                color: Theme.textMuted
                                font.family: Theme.fontSans
                                font.pixelSize: Theme.typeLabel
                                font.weight: Theme.weightLabel
                                font.letterSpacing: Theme.spacingLabel
                            }
                            Text {
                                text: profilePage.hasProfile ? userProfile.createdDate : "—"
                                color: Theme.textPrimary
                                font.family: Theme.fontMono
                                font.pixelSize: Theme.typeBody
                            }
                        }

                        ColumnLayout {
                            spacing: 2
                            Text {
                                text: "LAST LOGIN"
                                color: Theme.textMuted
                                font.family: Theme.fontSans
                                font.pixelSize: Theme.typeLabel
                                font.weight: Theme.weightLabel
                                font.letterSpacing: Theme.spacingLabel
                            }
                            Text {
                                text: profilePage.hasProfile ? userProfile.lastLogin : "—"
                                color: Theme.textPrimary
                                font.family: Theme.fontMono
                                font.pixelSize: Theme.typeBody
                            }
                        }
                    }
                }
            }
        }

        // Edit Profile Card
        Item {
            Layout.fillWidth: true
            implicitHeight: editCol.implicitHeight + 48

            GlassPanel {
                anchors.fill: parent
                radius: 22
            }

            ColumnLayout {
                id: editCol
                anchors.fill: parent
                anchors.margins: 24
                spacing: 18

                Text {
                    text: "PROFILE SETTINGS"
                    color: Theme.textMuted
                    font.family: Theme.fontSans
                    font.pixelSize: Theme.typeLabel
                    font.weight: Theme.weightLabel
                    font.letterSpacing: Theme.spacingLabel
                }

                // Display Name
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Text {
                        text: "Display Name"
                        color: Theme.textSecondary
                        font.family: Theme.fontSans
                        font.pixelSize: Theme.typeBody
                        font.weight: Font.Medium
                    }

                    TextField {
                        id: nameField
                        Layout.fillWidth: true
                        Layout.preferredHeight: 42
                        text: profilePage.draftName
                        onTextEdited: profilePage.draftName = text
                        placeholderText: "Enter display name"
                        color: Theme.textPrimary
                        placeholderTextColor: Theme.textMuted
                        font.family: Theme.fontSans
                        font.pixelSize: Theme.typeBody
                        leftPadding: 14
                        rightPadding: 14
                        background: Rectangle {
                            radius: 12
                            color: Theme.glassFillInner
                            border.width: 1
                            border.color: nameField.activeFocus ? Theme.accentPrimary : Theme.glassBorder
                        }
                    }
                }

                // Role
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Text {
                        text: "Role"
                        color: Theme.textSecondary
                        font.family: Theme.fontSans
                        font.pixelSize: Theme.typeBody
                        font.weight: Font.Medium
                    }

                    ComboBox {
                        id: roleCombo
                        Layout.fillWidth: true
                        Layout.preferredHeight: 42
                        model: profilePage.roleOptions
                        onActivated: profilePage.draftRole = currentText

                        contentItem: Text {
                            leftPadding: 14
                            rightPadding: 32
                            text: profilePage.draftRole
                            color: Theme.textPrimary
                            font.family: Theme.fontSans
                            font.pixelSize: Theme.typeBody
                            verticalAlignment: Text.AlignVCenter
                            elide: Text.ElideRight
                        }

                        background: Rectangle {
                            radius: 12
                            color: Theme.glassFillInner
                            border.width: 1
                            border.color: roleCombo.activeFocus ? Theme.accentPrimary : Theme.glassBorder
                        }
                    }
                }

                // Avatar Colour Picker
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        text: "Avatar Colour"
                        color: Theme.textSecondary
                        font.family: Theme.fontSans
                        font.pixelSize: Theme.typeBody
                        font.weight: Font.Medium
                    }

                    Flow {
                        Layout.fillWidth: true
                        spacing: 12

                        Repeater {
                            model: profilePage.colorSwatches
                            delegate: Rectangle {
                                id: swatch
                                required property string modelData
                                readonly property bool selected: profilePage.draftColor.toLowerCase() === swatch.modelData.toLowerCase()
                                width: 34
                                height: 34
                                radius: 17
                                color: swatch.modelData
                                border.width: selected ? 3 : 1
                                border.color: selected ? (Theme.isDark ? Theme.onAccentText : Theme.lightSelectionRing) : Theme.glassBorder
                                scale: (swMouse.pressed && !Theme.reduceMotion) ? 0.90
                                    : ((swMouse.containsMouse && !Theme.reduceMotion) ? 1.12 : 1.0)

                                Behavior on scale { NumberAnimation { duration: Theme.durationFast; easing.type: Theme.easingOut } }

                                Text {
                                    visible: swatch.selected
                                    anchors.centerIn: parent
                                    text: "✓"
                                    color: "#FFFFFF"
                                    font.pixelSize: 14
                                    font.weight: Font.Bold
                                }

                                MouseArea {
                                    id: swMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: profilePage.draftColor = swatch.modelData
                                }
                            }
                        }
                    }
                }

                // Save Row + Feedback
                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 8
                    spacing: 14

                    Rectangle {
                        Layout.preferredWidth: 168
                        Layout.preferredHeight: 42
                        radius: 12
                        color: saveMouse.containsMouse ? Qt.lighter(Theme.accentPrimary, 1.1) : Theme.accentPrimary
                        scale: (saveMouse.pressed && !Theme.reduceMotion) ? 0.96 : 1.0
                        Behavior on scale { NumberAnimation { duration: Theme.durationFast; easing.type: Theme.easingOut } }
                        Behavior on color { ColorAnimation { duration: Theme.durationFast } }

                        Text {
                            anchors.centerIn: parent
                            text: "Save Changes"
                            color: Theme.isDark ? "#061024" : "#FFFFFF"
                            font.family: Theme.fontSans
                            font.pixelSize: 13
                            font.weight: Font.Bold
                        }

                        MouseArea {
                            id: saveMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (profilePage.hasProfile) {
                                    userProfile.save(profilePage.draftName, profilePage.draftRole, profilePage.draftColor)
                                } else {
                                    profilePage.statusOk = false
                                    profilePage.statusMsg = "Profile backend unavailable (launch via main_login.py)"
                                    statusTimer.restart()
                                }
                            }
                        }
                    }

                    Text {
                        visible: profilePage.statusMsg.length > 0
                        text: (profilePage.statusOk ? "✓ " : "⚠ ") + profilePage.statusMsg
                        color: profilePage.statusOk ? Theme.statusNormal : Theme.statusCritical
                        font.family: Theme.fontSans
                        font.pixelSize: Theme.typeBody
                        font.weight: Font.Medium
                    }

                    Item { Layout.fillWidth: true }
                }
            }
        }
    }
}
