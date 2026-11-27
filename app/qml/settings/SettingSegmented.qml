import QtQuick
import LittleArms

// A segmented control in Rex's tab-strip style: one capsule, the chosen
// segment raised with a lighter fill and rim.
Rectangle {
    id: control
    property var choices: []
    property string value: ""
    signal picked(string id)

    // 0: as wide as its labels. Otherwise the segments share this width,
    // and when the labels can't fit even so, the choices become a pop-up
    // menu instead of segments cut to a letter each.
    property real maxWidth: 0
    readonly property real naturalWidth: natural.width + 4
    readonly property bool shared: maxWidth > 0 && naturalWidth > maxWidth
    readonly property bool asMenu: shared && (maxWidth - 4) / Math.max(1, choices.length) - 12 < longest.width
    implicitHeight: 26
    implicitWidth: naturalWidth
    width: asMenu ? Math.min(maxWidth, Math.max(120, menuFallback.implicitWidth))
         : maxWidth > 0 ? Math.min(naturalWidth, maxWidth) : naturalWidth

    // The widest label, which has to fit its share of the width.
    Text {
        id: longest
        visible: false
        text: control.choices.reduce((a, c) => c.title.length > a.length ? c.title : a, "")
        font.family: Style.uiFont
        font.pixelSize: 12
        font.weight: Font.Medium
    }
    SettingMenu {
        id: menuFallback
        visible: control.asMenu
        anchors.fill: parent
        choices: control.choices
        value: control.value
        onPicked: id => control.picked(id)
    }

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
    color: asMenu ? "transparent" : Style.t.field
    border.width: asMenu ? 0 : 1
    border.color: Style.t.cardBorder

    Row {
        id: segments
        visible: !control.asMenu
        anchors.centerIn: parent
        spacing: 0
        Repeater {
            model: control.choices
            delegate: Rectangle {
                id: seg
                required property var modelData
                required property int index
                readonly property bool chosen: modelData.id === control.value
                width: control.shared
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
