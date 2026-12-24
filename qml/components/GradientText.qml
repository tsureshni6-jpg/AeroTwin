import QtQuick
import ".."

Item {
    id: root

    property string text: ""
    property color startColor: Theme.accentPrimary
    property color endColor: Theme.accentSecondary
    property string fontFamily: Theme.fontSans
    property int fontPixelSize: Theme.typeValue
    property int fontWeight: Theme.weightValue
    property bool fontItalic: false
    property real fontLetterSpacing: 0
    property real lineHeight: 1.0
    property int elide: Text.ElideRight
    property int wrapMode: Text.NoWrap
    property int horizontalAlignment: Text.AlignLeft
    property bool showGlow: true

    implicitWidth: mainText.implicitWidth
    implicitHeight: mainText.implicitHeight

    // Soft ambient accent glow behind text (pure QML Text — reliable on every Qt backend)
    Text {
        visible: root.showGlow
        anchors.fill: mainText
        anchors.topMargin: 1
        anchors.leftMargin: 0
        text: root.text
        color: Qt.rgba(root.endColor.r, root.endColor.g, root.endColor.b, Theme.isDark ? 0.28 : 0.16)
        font.family: root.fontFamily
        font.pixelSize: root.fontPixelSize
        font.weight: root.fontWeight
        font.italic: root.fontItalic
        font.letterSpacing: root.fontLetterSpacing
        lineHeight: root.lineHeight
        elide: root.elide
        wrapMode: root.wrapMode
        horizontalAlignment: root.horizontalAlignment
    }

    // Crisp foreground accent text (never hidden with visible: false)
    Text {
        id: mainText
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        text: root.text
        color: root.startColor
        font.family: root.fontFamily
        font.pixelSize: root.fontPixelSize
        font.weight: root.fontWeight
        font.italic: root.fontItalic
        font.letterSpacing: root.fontLetterSpacing
        lineHeight: root.lineHeight
        elide: root.elide
        wrapMode: root.wrapMode
        horizontalAlignment: root.horizontalAlignment
    }
}
