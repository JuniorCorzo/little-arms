import QtQuick
import LittleArms

// A small capsule push button. `primary` fills it with the accent.
Rectangle {
    id: button
    property string text: ""
    property string icon: ""
    property bool primary: false
    signal clicked()

    implicitHeight: 26
    implicitWidth: content.implicitWidth + 24
    radius: Style.capsule(height)
    opacity: enabled ? 1 : 0.45
    color: primary ? (mouse.pressed ? Qt.darker(Style.t.accent, 1.1) : Style.t.accent)
         : mouse.pressed ? Style.t.containerActive
         : mouse.containsMouse ? Qt.lighter(Style.t.field, 1.12) : Style.t.field
    border.width: 1
    border.color: primary ? Qt.lighter(Style.t.accent, 1.15) : Style.t.popoverBorder
    Behavior on color { ColorAnimation { duration: Style.ms(90) } }

    Row {
        id: content
        anchors.centerIn: parent
        spacing: 6
        Icon {
            visible: !!button.icon
            name: button.icon
            size: 13
            anchors.verticalCenter: parent.verticalCenter
            color: button.primary ? Style.t.onAccent : Style.t.textSecondary
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: button.text
            color: button.primary ? Style.t.onAccent : Style.t.text
            font.family: Style.uiFont
            font.pixelSize: 12
            font.weight: Font.Medium
            renderType: Text.NativeRendering
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: button.enabled
        cursorShape: Qt.PointingHandCursor
        onClicked: button.clicked()
    }
}
