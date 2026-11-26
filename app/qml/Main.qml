import QtQuick
import QtQuick.Window
import LittleArms
import "Actions.js" as Actions
import "SettingsSchema.js" as Schema

Window {
    id: root
    width: 1280
    height: 800
    visible: true
    title: sessionLabel ? sessionLabel + " · Little Arms" : "Little Arms"
    color: Style.t.chrome

    readonly property var view: Workspace.viewJson ? JSON.parse(Workspace.viewJson) : null
    // titleRevision re-reads the blocks so every title follows Settings >
    // Terminal > Titles as soon as it changes.
    property int titleRevision: 0
    readonly property var blocks: titleRevision >= 0 && Workspace.blocksJson ? JSON.parse(Workspace.blocksJson) : ({})
    readonly property var sessions: Workspace.sessionsJson ? JSON.parse(Workspace.sessionsJson) : []
    readonly property string sessionLabel: {
        for (const s of sessions)
            if (s.session_id === Workspace.sessionId) return s.label || "untitled";
        return view && view.label ? view.label : "";
    }

    // Rex's toolbar layouts.
    readonly property string layoutMode: Prefs.toolbarLayout
    readonly property bool vertical: layoutMode === "left" || layoutMode === "right"
    readonly property bool sidebarShown: vertical && Prefs.sidebarVisible
    readonly property bool barShown: !sidebarShown
    readonly property bool barAtBottom: layoutMode === "below"

    readonly property real fontSize: Math.max(7, Style.t.monoSize + Prefs.fontDelta)
    property bool leaderActive: false

    Component.onCompleted: {
        Theme.setFollowOmarchy(Prefs.themeSource === "omarchy");
        Actions.preferGenerated = Prefs.prefersGeneratedTitles;
        Workspace.start(Prefs.lastSessionId);
        if (Prefs.clientLabel) Workspace.call("client.set_label", JSON.stringify({ label: Prefs.clientLabel }));
        Workspace.setTerminalTheme(JSON.stringify(Style.t.terminalTheme));
    }
    Connections {
        target: Theme
        function onTokensJsonChanged() { Workspace.setTerminalTheme(JSON.stringify(Style.t.terminalTheme)); }
    }
    Connections {
        target: Prefs
        function onThemeSourceChanged() { Theme.setFollowOmarchy(Prefs.themeSource === "omarchy"); }
        function onPrefersGeneratedTitlesChanged() {
            Actions.preferGenerated = Prefs.prefersGeneratedTitles;
            root.titleRevision++;
        }
        function onClientLabelChanged() { Workspace.call("client.set_label", JSON.stringify({ label: Prefs.clientLabel })); }
    }
    Connections {
        target: Workspace
        function onSessionIdChanged() { if (Workspace.sessionId) Prefs.lastSessionId = Workspace.sessionId; }
    }
    Connections {
        target: Remote
        function onHostSheetRequested(host) { hostSheet.show(host); }
    }

    // Actions the client performs itself; everything else goes to the server.
    function run(name, args) {
        switch (name) {
        case "client.palette.toggle": settingsWindow.hide(); commandPalette.toggle(); return;
        case "session.switch": openSessionPicker(); return;
        case "client.sidebar.toggle":
            if (vertical) Prefs.sidebarVisible = !Prefs.sidebarVisible;
            else { Prefs.toolbarLayout = "left"; Prefs.sidebarVisible = true; }
            return;
        case "client.tab_style.toggle":
            Prefs.toolbarLayout = vertical ? "above" : "left";
            Prefs.sidebarVisible = true;
            return;
        case "client.settings": settingsWindow.toggle(args && args.page ? args.page : ""); return;
        case "client.font.increase": Prefs.fontDelta += 1; return;
        case "client.font.decrease": Prefs.fontDelta -= 1; return;
        case "client.font.reset": Prefs.fontDelta = 0; return;
        case "client.theme.reload": Theme.reload(); return;
        case "client.sidebar.activity.toggle":
            if (sidebarShown) Prefs.sidebarShowsActivity = !Prefs.sidebarShowsActivity;
            else topBar.toggleActivity();
            return;
        case "client.sidebar.activity.by_session": Prefs.activityGrouping = "session"; return;
        case "client.sidebar.activity.by_priority": Prefs.activityGrouping = "priority"; return;
        case "client.host.add": Remote.addHost(); return;
        case "client.host.reconnect": Workspace.retryHost(Workspace.hostKey); return;
        case "server.tailscale.login": Remote.tailscaleSignIn(); return;
        case "server.tailscale.enable": Remote.tailscaleCall(name, { allow_tailnet_members: false }); return;
        case "server.tailscale.disable":
        case "server.tailscale.logout": Remote.tailscaleCall(name, {}); return;
        case "server.tailscale.copy_address":
            if (Remote.tailscale && Remote.tailscale.https && Remote.tailscale.https.url)
                clipboardProbe.copyText(Remote.tailscale.https.url);
            return;
        }
        // Settings commands: switches flip, an explicit value sets, and the
        // rest open Settings at their page.
        const setting = name.startsWith("client.setting.") ? Schema.rowForAction(name) : null;
        if (setting) {
            if (args && args.value !== undefined) Prefs[setting.key] = args.value;
            else if (setting.control === "switch") Prefs[setting.key] = !Prefs[setting.key];
            else settingsWindow.show(setting.page);
            return;
        }
        Workspace.runAction(name, JSON.stringify(args || {}));
    }

    function openSessionPicker() {
        if (barShown) sessionPicker.openUnder(topBar.sessionAnchor);
        else commandPalette.show("sessions", "");
    }

    function startLeader() {
        leaderActive = true;
        leaderTimeout.restart();
    }
    function leaderKey(text, key, modifiers) {
        if (key === Qt.Key_Shift || key === Qt.Key_Control || key === Qt.Key_Alt || key === Qt.Key_Meta)
            return; // wait for the real key
        leaderActive = false;
        if (key === Qt.Key_Escape) return;
        if (key === Qt.Key_Space && (modifiers & Qt.ControlModifier)) {
            // Ctrl+Space twice sends Ctrl+Space through to the program.
            const block = panes.focusedBlockId;
            if (block) Workspace.sendKey(block, JSON.stringify({ key: "space", mods: "ctrl", consumed_mods: "", text: "",
                                                                 unshifted_codepoint: 32, composing: false, action: "press" }));
            return;
        }
        const action = Actions.leaderAction(text);
        if (!action) return;
        if (action.page) commandPalette.show(action.page, "");
        else run(action.name, action.args);
    }
    Timer { id: leaderTimeout; interval: 4000; onTriggered: root.leaderActive = false }

    Sidebar {
        id: sidebar
        visible: root.sidebarShown
        width: Prefs.sidebarWidth
        height: parent.height
        x: root.layoutMode === "right" ? root.width - width : 0
        onRight: root.layoutMode === "right"
        sessions: root.sessions
        blocks: root.blocks
        currentSessionId: Workspace.sessionId
        onPaletteRequested: (page, sessionId) => {
            if (page.startsWith("settings")) settingsWindow.show(page.split(":")[1] || "");
            else commandPalette.show(page, sessionId);
        }
        onNewSessionRequested: root.run("session.new")
        onSettingsRequested: page => root.run("client.settings", { page: page })
    }

    TopBar {
        id: topBar
        visible: root.barShown
        width: parent.width
        height: implicitHeight
        y: root.barAtBottom ? root.height - height : 0
        sessions: root.sessions
        view: root.view
        blocks: root.blocks
        currentSessionId: Workspace.sessionId
        sessionLabel: root.sessionLabel
        onPaletteRequested: page => commandPalette.show(page, "")
        onSessionPickerRequested: anchor => sessionPicker.openUnder(anchor)
        onShowSidebarRequested: Prefs.sidebarVisible = true
    }

    PaneArea {
        id: panes
        readonly property real sideInset: root.sidebarShown ? sidebar.width : Style.gap
        x: root.sidebarShown && root.layoutMode === "left" ? sidebar.width : Style.gap
        y: root.barShown && !root.barAtBottom ? topBar.height : Style.gap
        width: root.width - sideInset - Style.gap
        height: root.height - (root.barShown ? topBar.height : Style.gap) - Style.gap
        view: root.view
        blocks: root.blocks
        fontSize: root.fontSize
        leaderActive: root.leaderActive
        onLeaderKey: (text, key, modifiers) => root.leaderKey(text, key, modifiers)

        // Dragging a pane over the sidebar or tab strip targets that tab.
        onPaneDragMoved: (blockId, p) => {
            sidebar.dragPoint = sidebar.visible ? mapToItem(sidebar, p.x, p.y) : Qt.point(-1, -1);
            topBar.dragPoint = topBar.visible ? mapToItem(topBar, p.x, p.y) : Qt.point(-1, -1);
        }
        onPaneDroppedOutside: (blockId, p) => {
            const target = sidebar.dropTarget || topBar.dropTarget;
            if (!target || target.session_id !== Workspace.sessionId || !target.focused_block_id) return;
            Workspace.call("session.move_block", JSON.stringify({ session_id: Workspace.sessionId, block_id: blockId,
                anchor_block_id: target.focused_block_id, direction: "horizontal", side: "after" }));
            Workspace.focusWindow(Workspace.sessionId, target.window_id);
        }
        onPaneDragEnded: {
            sidebar.dragPoint = Qt.point(-1, -1);
            topBar.dragPoint = Qt.point(-1, -1);
            sidebar.dropTarget = null;
            topBar.dropTarget = null;
        }
    }

    // While the server is away (restarting, or the network dropped), the
    // last screen stays up and a quiet capsule says we're on it.
    Rectangle {
        id: reconnecting
        readonly property bool shown: Workspace.status === "reconnecting" && !!root.view
        anchors.horizontalCenter: panes.horizontalCenter
        y: panes.y + 10
        z: 5
        width: reconnectRow.implicitWidth + 24
        height: 26
        radius: Style.capsule(26)
        color: Style.t.container
        border.width: 1
        border.color: Style.t.popoverBorder
        opacity: shown ? 1 : 0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: Style.ms(160) } }
        Row {
            id: reconnectRow
            anchors.centerIn: parent
            spacing: 7
            Icon {
                anchors.verticalCenter: parent.verticalCenter
                name: "refresh-cw"
                size: 13
                color: Style.t.textSecondary
                RotationAnimation on rotation { from: 0; to: 360; duration: 1400; loops: Animation.Infinite; running: reconnecting.shown }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Reconnecting to " + (Workspace.hostKey === "local" ? "the server" : Workspace.hostLabel) + "…"
                color: Style.t.textSecondary
                font.family: Style.uiFont
                font.pixelSize: 12
                renderType: Text.NativeRendering
            }
        }
        MouseArea { anchors.fill: parent; onClicked: Workspace.retryHost(Workspace.hostKey) }
    }

    Text {
        anchors.centerIn: panes
        visible: !root.view
        text: Workspace.status === "connecting" || !Workspace.status ? "Reaching for the server…" : Workspace.status
        color: Style.t.textSecondary
        font.family: Style.uiFont
        font.pixelSize: 15
    }

    LeaderHint {
        anchors.horizontalCenter: panes.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 32
        shown: root.leaderActive && Prefs.showsKeySequenceHints
    }

    CommandPalette {
        id: commandPalette
        anchors.fill: parent
        z: 10
        sessions: root.sessions
        blocks: root.blocks
        currentSessionId: Workspace.sessionId
        onRunAction: name => root.run(name)
        onClosed: panes.focusActive()
    }

    SettingsWindow {
        id: settingsWindow
        anchors.fill: parent
        z: 12
        onClosed: panes.focusActive()
    }

    SessionPicker {
        id: sessionPicker
        sessions: root.sessions
        currentSessionId: Workspace.sessionId
        onClosed: panes.focusActive()
    }

    HostSheet {
        id: hostSheet
        anchors.fill: parent
        z: 11
        onClosed: panes.focusActive()
    }

    // App shortcuts: Rex's defaults with Ctrl+Shift where Rex uses Cmd, the
    // Ghostty-style splits, Alt and Ctrl+Alt from Omarchy's tmux config, and
    // Ctrl+Space as the leader. A binding in init.lua will replace these once
    // the client reads its keymap from the server.
    Shortcut { sequence: "Ctrl+Space"; enabled: !commandPalette.open && !settingsWindow.open; onActivated: root.startLeader() }
    Shortcut { sequence: "Ctrl+Shift+P"; onActivated: root.run("client.palette.toggle") }
    Shortcut { sequence: "Ctrl+,"; onActivated: root.run("client.settings") }
    Shortcut { sequence: "Ctrl+Shift+K"; onActivated: root.run("session.switch") }
    Shortcut { sequence: "Ctrl+Shift+N"; onActivated: root.run("session.new") }
    Shortcut { sequence: "Ctrl+Shift+T"; onActivated: root.run("client.tab.new") }
    Shortcut { sequence: "Ctrl+Shift+W"; onActivated: root.run("pane.close") }
    Shortcut { sequences: ["Ctrl+Shift+D", "Ctrl+Shift+O"]; onActivated: root.run("pane.split.right") }
    Shortcut { sequence: "Ctrl+Shift+E"; onActivated: root.run("pane.split.down") }
    Shortcut { sequence: "Ctrl+Shift+Return"; onActivated: root.run("pane.zoom") }
    Shortcut { sequence: "Ctrl+Shift+Z"; onActivated: root.run("client.undo_close") }
    Shortcut { sequence: "Ctrl+."; onActivated: root.run("client.sidebar.activity.toggle") }
    Shortcut { sequence: "Ctrl+Alt+Return"; onActivated: root.run("pane.float") }
    Shortcut { sequence: "Ctrl+Alt+M"; onActivated: root.run("pane.minimize_floating") }
    Shortcut { sequence: "Ctrl+Alt+Shift+Return"; onActivated: root.run("pane.minimize_all_floating") }
    Shortcut { sequence: "Ctrl+Alt+Shift+Left"; onActivated: root.run("pane.move.left") }
    Shortcut { sequence: "Ctrl+Alt+Shift+Right"; onActivated: root.run("pane.move.right") }
    Shortcut { sequence: "Ctrl+Alt+Shift+Up"; onActivated: root.run("pane.move.up") }
    Shortcut { sequence: "Ctrl+Alt+Shift+Down"; onActivated: root.run("pane.move.down") }
    Shortcut { sequence: "Ctrl+Shift+S"; onActivated: root.run("client.tab_style.toggle") }
    Shortcut { sequences: ["Ctrl+?", "Ctrl+Shift+/"]; onActivated: root.run("client.sidebar.toggle") }
    Shortcut { sequence: "Alt+Return"; onActivated: root.run("pane.split.down") }
    Shortcut { sequence: "Alt+Shift+Return"; onActivated: root.run("pane.split.right") }
    Shortcut { sequence: "Ctrl+Tab"; onActivated: root.run("client.tab.next") }
    Shortcut { sequences: ["Ctrl+Shift+Tab", "Ctrl+Shift+Backtab"]; onActivated: root.run("client.tab.previous") }
    Shortcut { sequence: "Alt+Left"; onActivated: root.run("client.tab.previous") }
    Shortcut { sequence: "Alt+Right"; onActivated: root.run("client.tab.next") }
    Shortcut { sequence: "Ctrl+Alt+Left"; onActivated: root.run("pane.focus.left") }
    Shortcut { sequence: "Ctrl+Alt+Right"; onActivated: root.run("pane.focus.right") }
    Shortcut { sequence: "Ctrl+Alt+Up"; onActivated: root.run("pane.focus.up") }
    Shortcut { sequence: "Ctrl+Alt+Down"; onActivated: root.run("pane.focus.down") }
    Shortcut { sequences: ["Ctrl+=", "Ctrl++"]; onActivated: root.run("client.font.increase") }
    Shortcut { sequence: "Ctrl+-"; onActivated: root.run("client.font.decrease") }
    Shortcut { sequence: "Ctrl+0"; onActivated: root.run("client.font.reset") }
    Shortcut {
        sequences: ["Ctrl+Shift+V", "Shift+Insert"]
        onActivated: {
            const block = panes.focusedBlockId;
            const text = clipboardProbe.clipboardText();
            if (block && text) Workspace.paste(block, text);
        }
    }
    Repeater {
        model: 9
        delegate: Item {
            required property int index
            Shortcut { sequence: "Alt+" + (index + 1); onActivated: root.run("client.tab.goto", { index: index + 1 }) }
            Shortcut {
                sequence: "Alt+Shift+" + (index + 1)
                onActivated: if (index < root.sessions.length) Workspace.switchSession(root.sessions[index].session_id)
            }
        }
    }

    // Clipboard access lives on TerminalItem; an invisible one serves the window.
    TerminalItem { id: clipboardProbe; visible: false; width: 0; height: 0 }
}
