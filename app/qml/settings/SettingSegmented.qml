import QtQuick
import LittleArms

// A segmented control in Rex's tab-strip style: one capsule, the chosen
// segment raised with a lighter fill and rim.
Rectangle {
    id: control
    property var choices: []
    property string value: ""
    signal picked(string id)

    implicitHeight: 26
    implicitWidth: segments.implicitWidth + 4
    radius: Style.capsule(height)
    color: Style.t.field
    border.width: 1
    border.color: Style.t.cardBorder

    Row {
        id: segments
        anchors.centerIn: parent
        spacing: 0
        Repeater {
            model: control.choices
            delegate: Rectangle {
                id: seg
                required property var modelData
                required property int index
                readonly property bool chosen: modelData.id === control.value
                width: label.implicitWidth + 22
                height: control.height - 4
                radius: Style.capsule(height)
                color: chosen ? Style.t.containerActive : mouse.containsMouse ? Qt.alpha(Style.t.text, 0.06) : "transparent"
                border.width: chosen ? 1 : 0
                border.color: Qt.lighter(Style.t.containerActive, 1.45)
                Behavior on color { ColorAnimation { duration: Style.ms(90) } }

                Text {
                    id: label
                    anchors.centerIn: parent
                    text: seg.modelData.title
                    color: seg.chosen ? Style.t.text : Style.t.textSecondary
                    font.family: Style.uiFont
                    font.pixelSize: 12
                    font.weight: seg.chosen ? Font.Medium : Font.Normal
                    renderType: Text.NativeRendering
                }
                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: control.picked(seg.modelData.id)
                }
            }
        }
    }
}
