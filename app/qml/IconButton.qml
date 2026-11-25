import QtQuick
import LittleArms

Rectangle {
    id: button
    property alias icon: glyph.name
    property real iconSize: 16
    property color tint: JSON.parse(Theme.tokensJson).foreground
    property bool showDot: false
    property color dotColor: JSON.parse(Theme.tokensJson).accent
    signal clicked()

    readonly property var t: JSON.parse(Theme.tokensJson)
    implicitWidth: 28
    implicitHeight: 28
    radius: Math.min(t.radius, height / 2)
    color: mouse.containsMouse ? Qt.alpha(t.foreground, mouse.pressed ? 0.14 : 0.08) : "transparent"
    Behavior on color { ColorAnimation { duration: t.reduceMotion ? 0 : 90 } }

    Icon {
        id: glyph
        anchors.centerIn: parent
        size: button.iconSize
        color: Qt.alpha(button.tint, mouse.containsMouse ? 0.95 : 0.7)
    }

    Rectangle {
        visible: button.showDot
        width: 6
        height: 6
        radius: 3
        color: button.dotColor
        x: glyph.x + glyph.width - 3
        y: glyph.y - 1
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        onClicked: button.clicked()
    }
}
