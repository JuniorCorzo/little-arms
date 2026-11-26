import QtQuick
import LittleArms
import "Actions.js" as Actions

// Rex's horizontal toolbar (layouts Above and Below): the session button,
// one capsule of equal-width tabs, and the window's buttons.
Item {
    id: bar
    property var sessions: []
    property var view: null
    property var blocks: ({})
    property string currentSessionId: ""
    property string sessionLabel: ""
    signal paletteRequested(string page)
    signal sessionPickerRequested(Item anchor)
    signal showSidebarRequested()
    property alias sessionAnchor: sessionButton

    implicitHeight: 44

    Row {
        id: leading
        anchors.left: parent.left
        anchors.leftMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        // Back to the sidebar when it was hidden in a vertical layout.
        IconButton {
            visible: Prefs.toolbarLayout === "left" || Prefs.toolbarLayout === "right"
            anchors.verticalCenter: parent.verticalCenter
            icon: "panel-left"
            onClicked: bar.showSidebarRequested()
        }

        // The session button: a stack glyph, and the session's name once
        // there's more than one session to tell apart.
        Rectangle {
            id: sessionButton
            readonly property bool named: bar.sessions.length > 1
            anchors.verticalCenter: parent.verticalCenter
            height: 32
            width: named ? sessionRow.implicitWidth + 24 : 32
            radius: Style.capsule(32)
            color: sessionMouse.containsMouse ? Qt.alpha(Style.t.text, 0.08)
                 : named ? Style.t.container : "transparent"
            Row {
                id: sessionRow
                anchors.centerIn: parent
                spacing: 8
                Icon { name: "gallery-vertical-end"; size: 16; color: Qt.alpha(Style.t.text, 0.8)
                       anchors.verticalCenter: parent.verticalCenter }
                Text {
                    visible: sessionButton.named
                    anchors.verticalCenter: parent.verticalCenter
                    text: bar.sessionLabel
                    color: Style.t.text
                    font.family: Style.uiFont
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                    renderType: Text.NativeRendering
                }
            }
            MouseArea {
                id: sessionMouse
                anchors.fill: parent
                hoverEnabled: true
                onClicked: bar.sessionPickerRequested(sessionButton)
            }
        }
    }

    // One capsule holding the tabs; each tab is as wide as Rex's (about
    // 238pt) until they have to share the space.
    Rectangle {
        id: strip
        readonly property var windows: bar.view && bar.view.windows ? bar.view.windows : []
        readonly property real available: trailing.x - leading.x - leading.width - 16
        readonly property real tabWidth: windows.length ? Math.min(238, available / windows.length) : 0
        anchors.left: leading.right
        anchors.leftMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        height: 32
        width: tabWidth * windows.length
        radius: Style.capsule(32)
        color: Style.t.container

        Row {
            anchors.fill: parent
            Repeater {
                model: strip.windows
                delegate: Item {
                    id: tab
                    required property var modelData
                    required property int index
                    readonly property var info: bar.blocks[modelData.focused_block_id] || ({})
                    readonly property bool active: modelData.window_id === bar.view.active_window_id
                    readonly property bool nextActive: index + 1 < strip.windows.length
                                                       && strip.windows[index + 1].window_id === bar.view.active_window_id
                    width: strip.tabWidth
                    height: strip.height

                    Rectangle {
                        anchors.fill: parent
                        radius: Style.capsule(height)
                        color: tab.active ? Style.t.containerActive
                             : tabMouse.containsMouse ? Qt.alpha(Style.t.text, 0.04) : "transparent"
                        border.width: tab.active ? 1 : 0
                        border.color: Qt.alpha(Style.t.text, 0.1)
                    }
                    ProgramIcon {
                        id: tabIcon
                        anchors.left: parent.left
                        anchors.leftMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        program: tab.info.program || ""
                        title: tabText.text
                        size: 18
                    }
                    Text {
                        id: tabText
                        anchors.left: tabIcon.right
                        anchors.leftMargin: 9
                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        text: Actions.tabTitle(tab.modelData, bar.blocks)
                        elide: Text.ElideRight
                        color: tab.active ? Style.t.text : Qt.alpha(Style.t.text, 0.85)
                        font.family: Style.uiFont
                        font.pixelSize: 13
                        renderType: Text.NativeRendering
                    }
                    // Dividers sit between tabs that aren't the active one.
                    Rectangle {
                        visible: tab.index < strip.windows.length - 1 && !tab.active && !tab.nextActive
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        width: 1
                        height: 16
                        color: Style.t.divider
                    }
                    MouseArea {
                        id: tabMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                        onClicked: mouse => {
                            if (mouse.button === Qt.MiddleButton)
                                Workspace.runAction("client.tab.close", JSON.stringify({ window_id: tab.modelData.window_id }));
                            else
                                Workspace.focusWindow(bar.currentSessionId, tab.modelData.window_id);
                        }
                    }
                }
            }
        }
    }

    Row {
        id: trailing
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4
        IconButton { icon: "eye"; onClicked: bar.paletteRequested("") }
        IconButton { icon: "command"; onClicked: bar.paletteRequested("") }
        IconButton { icon: "plus"; iconSize: 17; onClicked: Workspace.runAction("client.tab.new", "{}") }
    }
}
