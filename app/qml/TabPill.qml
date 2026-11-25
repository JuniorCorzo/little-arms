import QtQuick
import LittleArms

// A tab in the toolbar: a capsule with the program's icon and a title that
// fades out instead of using an ellipsis.
Rectangle {
    id: pill
    property string title: ""
    property string program: ""
    property bool active: false
    property bool attention: false
    signal clicked()

    readonly property var t: JSON.parse(Theme.tokensJson)
    implicitHeight: 28
    implicitWidth: Math.min(260, Math.max(120, label.implicitWidth + 52))
    radius: Math.min(t.radius, height / 2)
    color: active ? Qt.alpha(t.foreground, 0.09)
         : mouse.containsMouse ? Qt.alpha(t.foreground, 0.05) : "transparent"
    border.width: 1
    border.color: active ? Qt.alpha(t.foreground, 0.13) : "transparent"
    Behavior on color { ColorAnimation { duration: t.reduceMotion ? 0 : 120 } }

    ProgramIcon {
        id: programIcon
        anchors.left: parent.left
        anchors.leftMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        program: pill.program
        size: 17
    }

    Item {
        id: clipBox
        anchors.left: programIcon.right
        anchors.leftMargin: 7
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        height: label.implicitHeight
        clip: true

        Text {
            id: label
            text: pill.title
            color: pill.active ? pill.t.brightForeground : Qt.alpha(pill.t.foreground, 0.72)
            font.family: pill.t.uiFont
            font.pixelSize: 13
            renderType: Text.NativeRendering
        }

        // Fade the end of a title that doesn't fit.
        Rectangle {
            visible: label.implicitWidth > clipBox.width
            anchors.right: parent.right
            width: 28
            height: parent.height
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "transparent" }
                GradientStop { position: 1; color: pill.t.darkBackground }
            }
        }
    }

    Rectangle {
        visible: pill.attention
        width: 7
        height: 7
        radius: 3.5
        color: pill.t.accent
        anchors.right: programIcon.right
        anchors.top: programIcon.top
        anchors.rightMargin: -3
        anchors.topMargin: -3
        border.width: 1.5
        border.color: pill.t.darkBackground
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        onClicked: pill.clicked()
    }
}
