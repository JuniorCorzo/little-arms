import QtQuick
import QtQuick.Controls.Basic as C
import QtQuick.Effects
import LittleArms

// A menu in Rex's style: a dark rounded panel with icon + title + shortcut
// rows, the hovered row filled with the accent. Items are plain objects:
//   { title, icon, shortcut, enabled, run: function() {} } or { separator: true }
C.Popup {
    id: menu
    property var items: []
    property int hovered: -1
    property real menuWidth: 244

    padding: 5
    margins: 8
    modal: false
    focus: true
    closePolicy: C.Popup.CloseOnEscape | C.Popup.CloseOnPressOutside
    implicitWidth: menuWidth

    function openAt(item, x, y) {
        Nav.engaged = true;
        parent = item;
        menu.x = x;
        menu.y = y;
        hovered = -1;
        rows.contentY = 0;
        open();
    }

    enter: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Style.ms(90) } }
    exit: Transition { NumberAnimation { property: "opacity"; from: 1; to: 0; duration: Style.ms(70) } }

    background: Rectangle {
        color: Style.t.container
        radius: Style.r(10)
        border.width: 1
        border.color: Style.t.popoverBorder
        // No layer effects under the software renderer, which can't draw them
        // (the card would vanish); it goes without its shadow instead.
        layer.enabled: GraphicsInfo.api !== GraphicsInfo.Software
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowOpacity: 0.5
            shadowBlur: 0.7
            shadowVerticalOffset: 6
        }
    }

    // Taller than the window allows (many hosts in a short window), the
    // rows scroll inside the menu.
    contentItem: Flickable {
        id: rows
        implicitHeight: column.implicitHeight
        contentHeight: column.implicitHeight
        clip: true
        interactive: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds
    Column {
        id: column
        width: menu.availableWidth
        spacing: 0

        Repeater {
            model: menu.items
            delegate: Item {
                id: row
                required property var modelData
                required property int index
                readonly property bool sep: !!modelData.separator
                readonly property bool enabledItem: !sep && modelData.enabled !== false
                readonly property bool lit: menu.hovered === index && enabledItem
                width: column.width
                height: sep ? 9 : 26

                Rectangle {
                    visible: row.sep
                    anchors.verticalCenter: parent.verticalCenter
                    x: 8
                    width: parent.width - 16
                    height: 1
                    color: Style.t.divider
                    opacity: 0.6
                }
                Rectangle {
                    visible: !row.sep
                    anchors.fill: parent
                    radius: Style.r(6)
                    color: row.lit ? Style.t.accent : "transparent"
                }
                Row {
                    visible: !row.sep
                    anchors.left: parent.left
                    anchors.leftMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8
                    opacity: row.enabledItem ? 1 : 0.4
                    Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        name: row.modelData.icon || ""
                        size: 15
                        visible: !!row.modelData.icon
                        color: row.lit ? Style.t.onAccent : Style.t.textSecondary
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        // What the icon and the shortcut or status leave, so a
                        // long name elides instead of running into it.
                        width: Math.max(0, Math.min(implicitWidth, row.width - 20 - (row.modelData.icon ? 23 : 0)
                                                    - (row.modelData.shortcut ? shortcutLabel.implicitWidth + 12 : 0)))
                        elide: Text.ElideRight
                        text: row.modelData.title || ""
                        textFormat: Text.PlainText
                        color: row.lit ? Style.t.onAccent : Style.t.text
                        font.family: Style.uiFont
                        font.pixelSize: 13
                        renderType: Text.NativeRendering
                    }
                }
                Text {
                    id: shortcutLabel
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !row.sep && !!row.modelData.shortcut
                    opacity: row.enabledItem ? 1 : 0.4
                    text: row.modelData.shortcut || ""
                    color: row.lit ? Qt.alpha(Style.t.onAccent, 0.8) : Style.t.textTertiary
                    font.family: Style.uiFont
                    font.pixelSize: 12
                    renderType: Text.NativeRendering
                }
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: !row.sep
                    onEntered: menu.hovered = row.index
                    onExited: if (menu.hovered === row.index) menu.hovered = -1
                    onClicked: {
                        if (!row.enabledItem) return;
                        menu.close();
                        if (row.modelData.run) row.modelData.run();
                    }
                }
            }
        }
    }
}
}
