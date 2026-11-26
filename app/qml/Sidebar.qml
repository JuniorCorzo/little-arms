import QtQuick
import LittleArms
import "Actions.js" as Actions

// Rex's vertical layout: every session as a group of tab rows, with the
// window's toolbar buttons on top and session buttons at the bottom.
Item {
    id: sidebar
    property var sessions: []
    property var blocks: ({})
    property string currentSessionId: ""
    property bool onRight: false
    signal paletteRequested(string page, string sessionId)
    signal newSessionRequested()

    property string filter: ""
    property bool filtering: false
    property var collapsed: JSON.parse(Prefs.collapsedSessions || "[]")

    function isCollapsed(id) { return collapsed.indexOf(id) >= 0; }
    function toggleCollapsed(id) {
        const next = collapsed.slice();
        const at = next.indexOf(id);
        if (at >= 0) next.splice(at, 1); else next.push(id);
        Prefs.collapsedSessions = JSON.stringify(next);
    }

    // Top: sidebar toggle at the outer edge, the window's buttons inside.
    Item {
        id: top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: 44

        IconButton {
            id: toggle
            icon: sidebar.onRight ? "panel-right" : "panel-left"
            anchors.verticalCenter: parent.verticalCenter
            x: sidebar.onRight ? parent.width - width - 10 : 10
            onClicked: Prefs.sidebarVisible = false
        }
        Row {
            anchors.verticalCenter: parent.verticalCenter
            x: sidebar.onRight ? 10 : parent.width - width - 10
            spacing: 2
            layoutDirection: sidebar.onRight ? Qt.RightToLeft : Qt.LeftToRight
            IconButton { icon: "eye"; onClicked: sidebar.paletteRequested("", "") }
            IconButton { icon: "command"; onClicked: sidebar.paletteRequested("", "") }
            IconButton { icon: "plus"; iconSize: 17; onClicked: Workspace.runAction("client.tab.new", "{}") }
        }
    }

    // Filter field, shown by the filter button.
    Rectangle {
        id: filterBox
        visible: sidebar.filtering
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: top.bottom
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        height: visible ? 28 : 0
        radius: Style.capsule(28)
        color: Style.t.field
        Icon { id: filterIcon; name: "search"; size: 13; color: Style.t.textSecondary
               anchors.left: parent.left; anchors.leftMargin: 10; anchors.verticalCenter: parent.verticalCenter }
        TextInput {
            id: filterInput
            anchors.left: filterIcon.right
            anchors.leftMargin: 7
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            color: Style.t.text
            font.family: Style.uiFont
            font.pixelSize: 13
            clip: true
            onTextChanged: sidebar.filter = text
            Keys.onEscapePressed: { text = ""; sidebar.filtering = false; }
            Text { visible: !filterInput.text; text: "Filter tabs"; color: Style.t.textTertiary; font: filterInput.font }
        }
    }

    Flickable {
        id: list
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: filterBox.bottom
        anchors.topMargin: sidebar.filtering ? 6 : 0
        anchors.bottom: bottom.top
        contentHeight: groups.implicitHeight + 8
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        // Right-click on empty space: the sidebar menu.
        MouseArea {
            width: list.width
            height: Math.max(list.height, groups.implicitHeight)
            acceptedButtons: Qt.RightButton
            onClicked: mouse => {
                sidebarMenu.items = [
                    { title: "New Tab", icon: "plus", shortcut: "Ctrl+Shift+T", run: () => Workspace.runAction("client.tab.new", "{}") },
                    { separator: true },
                    { title: "Rename Session…", icon: "pencil", run: () => sidebar.paletteRequested("rename-session", sidebar.currentSessionId) },
                    { title: "Close Session", icon: "x", run: () => Workspace.runAction("session.close", "{}") },
                    { separator: true },
                    { title: "New Session", icon: "gallery-vertical-end", shortcut: "Ctrl+Shift+N", run: () => sidebar.newSessionRequested() },
                    { title: "Add Remote Host…", icon: "globe", enabled: false },
                    { separator: true },
                    { title: "Toolbar Layout…", icon: "panel-left", run: () => sidebar.paletteRequested("toolbar-layout", "") },
                    { title: "Settings…", icon: "settings", shortcut: "Ctrl+,", run: () => sidebar.paletteRequested("settings", "") },
                ];
                sidebarMenu.openAt(list, mouse.x, mouse.y);
            }
        }

        Column {
            id: groups
            width: list.width
            spacing: 6

            Repeater {
                model: sidebar.sessions
                delegate: Column {
                    id: group
                    required property var modelData
                    readonly property string sid: modelData.session_id
                    readonly property bool collapsed: sidebar.isCollapsed(sid)
                    width: groups.width
                    spacing: 2

                    // Session header: its label, with new-tab and collapse on hover.
                    Item {
                        id: header
                        width: parent.width
                        height: 26
                        HoverHandler { id: headerHover }
                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: 20
                            anchors.right: headerButtons.left
                            anchors.verticalCenter: parent.verticalCenter
                            text: group.modelData.label || "untitled"
                            elide: Text.ElideRight
                            color: Style.t.textSecondary
                            font.family: Style.uiFont
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            renderType: Text.NativeRendering
                        }
                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onClicked: mouse => {
                                if (mouse.button === Qt.RightButton) {
                                    const sid = group.sid;
                                    const args = JSON.stringify({ session_id: sid });
                                    sessionMenu.items = [
                                        { title: "New Tab in Session", icon: "plus", run: () => Workspace.runAction("client.tab.new", args) },
                                        { separator: true },
                                        { title: "Rename Session…", icon: "pencil", run: () => sidebar.paletteRequested("rename-session", sid) },
                                        { separator: true },
                                        { title: "Move Session Up", icon: "arrow-up", enabled: sidebar.sessions[0].session_id !== sid,
                                          run: () => Workspace.runAction("session.move_up", args) },
                                        { title: "Move Session Down", icon: "arrow-down",
                                          enabled: sidebar.sessions[sidebar.sessions.length - 1].session_id !== sid,
                                          run: () => Workspace.runAction("session.move_down", args) },
                                        { separator: true },
                                        { title: "Close Session", icon: "x", run: () => Workspace.runAction("session.close", args) },
                                    ];
                                    sessionMenu.openAt(header, mouse.x, mouse.y);
                                } else {
                                    Workspace.switchSession(group.sid);
                                }
                            }
                        }
                        Row {
                            id: headerButtons
                            anchors.right: parent.right
                            anchors.rightMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            opacity: headerHover.hovered ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: Style.ms(100) } }
                            IconButton { implicitWidth: 22; implicitHeight: 22; iconSize: 14; icon: "circle-plus"
                                onClicked: Workspace.runAction("client.tab.new", JSON.stringify({ session_id: group.sid })) }
                            IconButton { implicitWidth: 22; implicitHeight: 22; iconSize: 14; icon: "chevron-down"
                                rotation: group.collapsed ? -90 : 0
                                onClicked: sidebar.toggleCollapsed(group.sid) }
                        }
                    }

                    Repeater {
                        model: group.collapsed ? [] : (group.modelData.windows || [])
                        delegate: Rectangle {
                            id: row
                            required property var modelData
                            readonly property var info: sidebar.blocks[modelData.focused_block_id] || ({})
                            readonly property string title: Actions.tabTitle(modelData, sidebar.blocks)
                            readonly property bool selected: group.sid === sidebar.currentSessionId
                                                             && modelData.window_id === group.modelData.active_window_id
                            visible: !sidebar.filter || title.toLowerCase().indexOf(sidebar.filter.toLowerCase()) >= 0
                            x: 9
                            width: group.width - 20
                            height: visible ? 30 : 0
                            radius: Style.capsule(30)
                            color: selected ? Style.t.containerActive
                                 : rowHover.hovered ? Qt.alpha(Style.t.text, 0.05) : "transparent"
                            border.width: selected ? 1 : 0
                            border.color: Qt.alpha(Style.t.text, 0.1)
                            HoverHandler { id: rowHover }

                            ProgramIcon {
                                id: rowIcon
                                anchors.left: parent.left
                                anchors.leftMargin: 11
                                anchors.verticalCenter: parent.verticalCenter
                                program: row.info.program || ""
                                title: row.title
                                size: 16
                            }
                            Text {
                                anchors.left: rowIcon.right
                                anchors.leftMargin: 9
                                anchors.right: close.left
                                anchors.rightMargin: 6
                                anchors.verticalCenter: parent.verticalCenter
                                text: row.title
                                elide: Text.ElideRight
                                color: Style.t.text
                                font.family: Style.uiFont
                                font.pixelSize: 13
                                renderType: Text.NativeRendering
                            }
                            MouseArea {
                                anchors.fill: parent
                                acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                                onClicked: mouse => {
                                    if (mouse.button === Qt.MiddleButton)
                                        Workspace.runAction("client.tab.close", JSON.stringify({ session_id: group.sid, window_id: row.modelData.window_id }));
                                    else
                                        Workspace.focusWindow(group.sid, row.modelData.window_id);
                                }
                            }
                            IconButton {
                                id: close
                                anchors.right: parent.right
                                anchors.rightMargin: 5
                                anchors.verticalCenter: parent.verticalCenter
                                implicitWidth: 20
                                implicitHeight: 20
                                iconSize: 12
                                icon: "x"
                                visible: rowHover.hovered || row.selected
                                opacity: rowHover.hovered ? 1 : 0
                                onClicked: Workspace.runAction("client.tab.close", JSON.stringify({ session_id: group.sid, window_id: row.modelData.window_id }))
                            }
                        }
                    }
                }
            }
        }
    }

    // Bottom: filter on the outer side, new session and remote host inside.
    Item {
        id: bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 40
        IconButton {
            icon: "list-filter"
            active: sidebar.filtering
            anchors.verticalCenter: parent.verticalCenter
            x: sidebar.onRight ? parent.width - width - 10 : 10
            onClicked: {
                sidebar.filtering = !sidebar.filtering;
                if (sidebar.filtering) filterInput.forceActiveFocus();
                else filterInput.text = "";
            }
        }
        Row {
            anchors.verticalCenter: parent.verticalCenter
            x: sidebar.onRight ? 10 : parent.width - width - 10
            spacing: 2
            IconButton { icon: "gallery-vertical-end"; onClicked: sidebar.newSessionRequested() }
            IconButton { icon: "globe"; restOpacity: 0.35 }
        }
    }

    ContextMenu { id: sessionMenu }
    ContextMenu { id: sidebarMenu }
}
