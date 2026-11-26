import QtQuick
import LittleArms

// A segmented control in Rex's tab-strip style: one capsule, the chosen
// segment raised with a lighter fill and rim.
Rectangle {
    id: control
    property var choices: []
    property string value: ""
    signal picked(string id)

    // 0: as wide as its labels. Otherwise the segments share this width and
    // their labels elide.
    property real maxWidth: 0
    readonly property real naturalWidth: natural.width + 4
    implicitHeight: 26
    implicitWidth: naturalWidth
    width: maxWidth > 0 ? Math.min(naturalWidth, maxWidth) : naturalWidth

    // The labels at full size, to measure the natural width.
    Row {
        id: natural
        visible: false
        Repeater {
            model: control.choices
            delegate: Text {
                required property var modelData
                width: implicitWidth + 22
                text: modelData.title
                font.family: Style.uiFont
                font.pixelSize: 12
                font.weight: Font.Medium
            }
        }
    }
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
                width: control.maxWidth > 0 && control.naturalWidth > control.maxWidth
                       ? (control.maxWidth - 4) / Math.max(1, control.choices.length) : label.implicitWidth + 22
                height: control.height - 4
                radius: Style.capsule(height)
                color: chosen ? Style.t.containerActive : mouse.containsMouse ? Qt.alpha(Style.t.text, 0.06) : "transparent"
                border.width: chosen ? 1 : 0
                border.color: Qt.lighter(Style.t.containerActive, 1.45)
                Behavior on color { ColorAnimation { duration: Style.ms(90) } }

                Text {
                    id: label
                    anchors.centerIn: parent
                    width: Math.min(implicitWidth, seg.width - 12)
                    elide: Text.ElideRight
                    horizontalAlignment: Text.AlignHCenter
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
