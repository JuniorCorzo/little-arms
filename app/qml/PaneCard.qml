import QtQuick
import QtQuick.Window
import LittleArms
import "Actions.js" as Actions

// One pane: a rounded card with a header (program, title, pane buttons) and
// the terminal. The focused pane gets an accent border.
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

    readonly property var t: JSON.parse(Theme.tokensJson)
    radius: t.radius
    color: t.background
    border.width: focused ? Math.max(1.5, Math.min(2, t.borderSize)) : 1
    border.color: focused ? t.accent : Qt.alpha(t.foreground, 0.07)
    Behavior on border.color { ColorAnimation { duration: t.reduceMotion ? 0 : 120 } }

    function takeFocus() { term.forceActiveFocus(); }

    HoverHandler { id: hover }

    // Header
    Item {
        id: header
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 1
        height: 30

        ProgramIcon {
            id: headerIcon
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            program: card.info.program || ""
            size: 15
        }
        Text {
            anchors.left: headerIcon.right
            anchors.leftMargin: 7
            anchors.right: buttons.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            text: Actions.displayTitle(card.info) || "shell"
            elide: Text.ElideRight
            color: Qt.alpha(card.t.foreground, card.focused ? 0.92 : 0.6)
            font.family: card.t.uiFont
            font.pixelSize: 13
            renderType: Text.NativeRendering
        }
        Row {
            id: buttons
            anchors.right: parent.right
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            spacing: 0
            opacity: hover.hovered || card.focused ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: card.t.reduceMotion ? 0 : 120 } }

            IconButton { implicitWidth: 24; implicitHeight: 24; iconSize: 14; icon: "columns-2"
                onClicked: Workspace.runAction("pane.split.right", JSON.stringify({ block_id: card.blockId })) }
            IconButton { implicitWidth: 24; implicitHeight: 24; iconSize: 14; icon: "rows-2"
                onClicked: Workspace.runAction("pane.split.down", JSON.stringify({ block_id: card.blockId })) }
            IconButton { implicitWidth: 24; implicitHeight: 24; iconSize: 14; icon: "picture-in-picture-2"
                onClicked: Workspace.runAction("pane.float", JSON.stringify({ block_id: card.blockId })) }
            IconButton { implicitWidth: 24; implicitHeight: 24; iconSize: 14; icon: "maximize-2"
                onClicked: Workspace.runAction("pane.zoom", JSON.stringify({ block_id: card.blockId })) }
            IconButton { implicitWidth: 24; implicitHeight: 24; iconSize: 14; icon: "x"
                onClicked: Workspace.runAction("pane.close", JSON.stringify({ block_id: card.blockId })) }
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
        anchors.bottomMargin: 6
        blockId: card.blockId
        fontFamily: card.t.monoFont
        fontSize: card.fontSize
        background: card.t.background
        foreground: card.t.foreground
        cursorColor: card.t.brightForeground
        active: card.focused
        interceptKeys: card.leaderActive

        onKeyInput: json => Workspace.sendKey(card.blockId, json)
        onTextInput: text => Workspace.writeText(card.blockId, text)
        onWheelInput: json => Workspace.blockEvent(card.blockId, "wheel", json)
        onInterceptedKey: (text, key, modifiers) => card.leaderKey(text, key, modifiers)
        onActiveFocusChanged: if (activeFocus && !card.focused) Workspace.focusBlock(card.blockId)
        onGridChanged: resizeTimer.restart()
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

    // Quiet the panes that don't have focus.
    Rectangle {
        anchors.fill: parent
        radius: card.radius
        color: card.t.darkBackground
        opacity: card.focused ? 0 : 0.18
        Behavior on opacity { NumberAnimation { duration: card.t.reduceMotion ? 0 : 140 } }
    }
}
