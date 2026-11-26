import QtQuick
import LittleArms

// A titled group of rows in a rounded box, like the grouped sections of
// Rex's Settings window.
Column {
    id: group
    property string title: ""
    property string note: ""
    default property alias rows: box.data

    width: parent ? parent.width : 400
    spacing: 7

    Text {
        visible: !!group.title
        leftPadding: 4
        text: group.title
        color: Style.t.text
        font.family: Style.uiFont
        font.pixelSize: 13
        font.weight: Font.DemiBold
        renderType: Text.NativeRendering
    }

    Rectangle {
        width: parent.width
        height: box.implicitHeight
        radius: Style.r(10)
        color: Style.t.container
        border.width: 1
        border.color: Style.t.cardBorder

        Column {
            id: box
            width: parent.width
        }
    }

    Text {
        visible: !!group.note
        width: parent.width
        leftPadding: 4
        rightPadding: 4
        text: group.note
        color: Style.t.textSecondary
        font.family: Style.uiFont
        font.pixelSize: 11
        wrapMode: Text.Wrap
        renderType: Text.NativeRendering
    }
}
