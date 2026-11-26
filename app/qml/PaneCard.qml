import QtQuick
import QtQuick.Window
import LittleArms
import "Actions.js" as Actions

// One pane, drawn like Rex's: a card a shade lighter than the window with a
// hairline edge, a header inside it (program icon, title, five pane buttons)
// and the terminal under it.
Rectangle {
    id: card
    property string paneBlockId
    property var info: ({})
    property bool focused: false
    property bool floatingPane: false
    property bool leaderActive: false
    property real fontSize: 13
    readonly property string blockId: paneBlockId
    signal leaderKey(string text, int key, int modifiers)

    radius: Style.radius
    color: Style.t.card
    border.width: Prefs.highlightFocusedPane && focused ? 2 : 1
    border.color: Prefs.highlightFocusedPane && focused ? Style.t.accent : Style.t.cardBorder

    function takeFocus() { term.forceActiveFocus(); }
    function act(name) { Workspace.runAction(name, JSON.stringify({ block_id: card.blockId })); }

    HoverHandler { id: hover }

    Item {
        id: header
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: 36

        ProgramIcon {
            id: headerIcon
            anchors.left: parent.left
            anchors.leftMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            program: card.info.program || ""
            title: titleText.text
            size: 16
        }
        Text {
            id: titleText
            anchors.left: headerIcon.right
            anchors.leftMargin: 7
            anchors.right: buttons.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            text: Actions.displayTitle(card.info) || "shell"
            elide: Text.ElideRight
            color: Style.t.text
            font.family: Style.uiFont
            font.pixelSize: 13
            font.weight: Font.Medium
            renderType: Text.NativeRendering
        }
        Row {
            id: buttons
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 0
            opacity: hover.hovered ? 1 : 0.75
            Behavior on opacity { NumberAnimation { duration: Style.ms(120) } }
            IconButton { implicitWidth: 24; implicitHeight: 24; iconSize: 14; icon: "columns-2"; restOpacity: 0.45
                onClicked: card.act("pane.split.right") }
            IconButton { implicitWidth: 24; implicitHeight: 24; iconSize: 14; icon: "rows-2"; restOpacity: 0.45
                onClicked: card.act("pane.split.down") }
            IconButton { implicitWidth: 24; implicitHeight: 24; iconSize: 14; icon: "copy"; restOpacity: 0.45
                onClicked: card.act("pane.float") }
            IconButton { implicitWidth: 24; implicitHeight: 24; iconSize: 14; icon: "maximize-2"; restOpacity: 0.45
                onClicked: card.act("pane.zoom") }
            IconButton { implicitWidth: 24; implicitHeight: 24; iconSize: 14; icon: "x"; restOpacity: 0.45
                onClicked: card.act("pane.close") }
        }
    }

    TerminalItem {
        id: term
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: header.bottom
        anchors.bottom: parent.bottom
        anchors.leftMargin: 10
        anchors.rightMargin: 8
        anchors.topMargin: 8
        anchors.bottomMargin: 8
        blockId: card.blockId
        fontFamily: Style.monoFont
        fontSize: card.fontSize
        background: Style.t.card
        foreground: Style.t.text
        cursorColor: Style.t.brightForeground
        active: card.focused
        interceptKeys: card.leaderActive

        onKeyInput: json => Workspace.sendKey(card.blockId, json)
        onTextInput: text => Workspace.writeText(card.blockId, text)
        onWheelInput: json => Workspace.blockEvent(card.blockId, "wheel", json)
        onInterceptedKey: (text, key, modifiers) => card.leaderKey(text, key, modifiers)
        onActiveFocusChanged: if (activeFocus && !card.focused) Workspace.focusBlock(card.blockId)
        onGridChanged: resizeTimer.restart()
        onContextMenuRequested: (x, y) => {
            paneMenu.items = [
                { title: "Copy", icon: "copy", enabled: false },
                { title: "Paste", icon: "clipboard-paste", shortcut: "Ctrl+Shift+V",
                  run: () => { const text = term.clipboardText(); if (text) Workspace.paste(card.blockId, text); } },
                { separator: true },
                { title: "Split Right", icon: "columns-2", shortcut: "Ctrl+Shift+D", run: () => card.act("pane.split.right") },
                { title: "Split Left", icon: "columns-2", run: () => card.act("pane.split.left") },
                { title: "Split Down", icon: "rows-2", shortcut: "Ctrl+Shift+E", run: () => card.act("pane.split.down") },
                { title: "Split Up", icon: "rows-2", run: () => card.act("pane.split.up") },
                { title: "Float Pane", icon: "copy", run: () => card.act("pane.float") },
                { title: "Zoom Pane", icon: "maximize-2", shortcut: "Ctrl+Shift+Enter", run: () => card.act("pane.zoom") },
                { separator: true },
                { title: "Close Pane", icon: "x", shortcut: "Ctrl+Shift+W", run: () => card.act("pane.close") },
                { title: "Reset Terminal", icon: "rotate-ccw", run: () => card.act("pane.reset") },
            ];
            paneMenu.openAt(term, x, y);
        }
        Component.onCompleted: resizeTimer.restart()

        Timer {
            id: resizeTimer
            interval: 60
            onTriggered: {
                const dpr = Screen.devicePixelRatio;
                Workspace.resizeBlock(card.blockId, term.columns, term.rows,
                                      Math.round(term.cellWidth * dpr), Math.round(term.cellHeight * dpr));
            }
        }
    }

    ContextMenu { id: paneMenu }
}
