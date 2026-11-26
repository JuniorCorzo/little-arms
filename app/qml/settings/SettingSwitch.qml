import QtQuick
import LittleArms

// An on/off switch: a capsule track that fills with the accent when on.
Item {
    id: control
    property bool checked: false
    signal toggled(bool checked)

    implicitWidth: 34
    implicitHeight: 20
    activeFocusOnTab: true
    opacity: enabled ? 1 : 0.5

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: control.checked ? Style.t.accent : Style.t.field
        border.width: 1
        border.color: control.checked ? Qt.lighter(Style.t.accent, 1.15) : Style.t.popoverBorder
        Behavior on color { ColorAnimation { duration: Style.ms(120) } }

        Rectangle {
            width: parent.height - 4
            height: width
            radius: width / 2
            y: 2
            x: control.checked ? parent.width - width - 2 : 2
            color: control.checked ? Style.t.onAccent : Qt.alpha(Style.t.text, 0.85)
            Behavior on x { NumberAnimation { duration: Style.ms(120); easing.type: Easing.OutCubic } }
        }
    }

    Rectangle {
        visible: control.activeFocus
        anchors.fill: parent
        anchors.margins: -3
        radius: height / 2
        color: "transparent"
        border.width: 2
        border.color: Qt.alpha(Style.t.accent, 0.6)
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: control.toggled(!control.checked)
    }
    Keys.onSpacePressed: control.toggled(!control.checked)
    Keys.onReturnPressed: control.toggled(!control.checked)
}
