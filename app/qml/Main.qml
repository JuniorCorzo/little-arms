import QtQuick
import QtQuick.Window
import LittleArms
import "Actions.js" as Actions

Window {
    id: root
    width: 1280
    height: 800
    visible: true
    title: sessionLabel ? sessionLabel + " · Little Arms" : "Little Arms"
    color: t.darkBackground

    readonly property var t: JSON.parse(Theme.tokensJson)
    readonly property var view: Workspace.viewJson ? JSON.parse(Workspace.viewJson) : null
    readonly property var blocks: Workspace.blocksJson ? JSON.parse(Workspace.blocksJson) : ({})
    readonly property var sessions: Workspace.sessionsJson ? JSON.parse(Workspace.sessionsJson) : []
    readonly property string sessionLabel: {
        for (const s of sessions)
            if (s.session_id === Workspace.sessionId) return s.label || "untitled";
        return view && view.label ? view.label : "";
    }
    readonly property var activeWindow: {
        if (!view || !view.windows) return null;
        for (const w of view.windows) if (w.window_id === view.active_window_id) return w;
        return null;
    }
    property real fontDelta: 0
    readonly property real fontSize: Math.max(7, t.monoSize + fontDelta)
    property bool leaderActive: false

    Component.onCompleted: {
        Workspace.start();
        Workspace.setTerminalTheme(JSON.stringify(t.terminalTheme));
    }
    Connections {
        target: Theme
        function onTokensJsonChanged() { Workspace.setTerminalTheme(JSON.stringify(root.t.terminalTheme)); }
    }

    function run(name, args) {
        switch (name) {
        case "client.commandPalette.toggle": commandPalette.toggle(); return;
        case "client.font.increase": fontDelta += 1; return;
        case "client.font.decrease": fontDelta -= 1; return;
        case "client.font.reset": fontDelta = 0; return;
        case "client.theme.reload": Theme.reload(); return;
        }
        Workspace.runAction(name, JSON.stringify(args || {}));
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
        if (action.page) commandPalette.show(action.page);
        else run(action.name, action.args);
    }
    Timer { id: leaderTimeout; interval: 4000; onTriggered: root.leaderActive = false }

    Toolbar {
        id: toolbar
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        view: root.view
        blocks: root.blocks
        sessionLabel: root.sessionLabel
        hostLabel: Workspace.hostLabel
        onSessionClicked: commandPalette.show("sessions")
        onPaletteClicked: commandPalette.toggle()
        onActivityClicked: commandPalette.toggle()
    }

    PaneArea {
        id: panes
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: toolbar.bottom
        anchors.bottom: parent.bottom
        anchors.leftMargin: root.t.gaps / 2
        anchors.rightMargin: root.t.gaps / 2
        anchors.bottomMargin: root.t.gaps / 2
        view: root.view
        blocks: root.blocks
        fontSize: root.fontSize
        leaderActive: root.leaderActive
        onLeaderKey: (text, key, modifiers) => root.leaderKey(text, key, modifiers)
    }

    Text {
        anchors.centerIn: panes
        visible: !root.view
        text: Workspace.status === "connecting" || !Workspace.status ? "Reaching for the server…" : Workspace.status
        color: Qt.alpha(root.t.foreground, 0.6)
        font.family: root.t.uiFont
        font.pixelSize: 15
    }

    LeaderHint {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 28
        shown: root.leaderActive
    }

    CommandPalette {
        id: commandPalette
        anchors.fill: parent
        z: 10
        sessions: root.sessions
        currentSessionId: Workspace.sessionId
        currentSessionLabel: root.sessionLabel
        currentTabLabel: Actions.windowLabel(root.activeWindow)
        onRunAction: name => root.run(name)
        onClosed: panes.focusActive()
    }

    // App shortcuts. Ctrl+Shift for app actions (Ghostty's Linux defaults,
    // and what Omarchy's Super+C/V sends to terminals), Alt and Ctrl+Alt for
    // panes and tabs as in Omarchy's tmux config, Ctrl+Space as the leader.
    Shortcut { sequence: "Ctrl+Space"; enabled: !commandPalette.open; onActivated: root.startLeader() }
    Shortcut { sequence: "Ctrl+Shift+P"; onActivated: commandPalette.toggle() }
    Shortcut { sequence: "Ctrl+Shift+T"; onActivated: root.run("client.tab.new") }
    Shortcut { sequence: "Ctrl+Shift+W"; onActivated: root.run("pane.close") }
    Shortcut { sequence: "Ctrl+Shift+O"; onActivated: root.run("pane.split.right") }
    Shortcut { sequence: "Ctrl+Shift+E"; onActivated: root.run("pane.split.down") }
    Shortcut { sequence: "Ctrl+Shift+Return"; onActivated: root.run("pane.zoom") }
    Shortcut { sequence: "Alt+Return"; onActivated: root.run("pane.split.down") }
    Shortcut { sequence: "Alt+Shift+Return"; onActivated: root.run("pane.split.right") }
    Shortcut { sequence: "Ctrl+Tab"; onActivated: root.run("client.tab.next") }
    Shortcut { sequence: "Ctrl+Shift+Tab"; onActivated: root.run("client.tab.previous") }
    Shortcut { sequence: "Ctrl+Shift+Backtab"; onActivated: root.run("client.tab.previous") }
    Shortcut { sequence: "Alt+Left"; onActivated: root.run("client.tab.previous") }
    Shortcut { sequence: "Alt+Right"; onActivated: root.run("client.tab.next") }
    Shortcut { sequence: "Ctrl+Alt+Left"; onActivated: root.run("pane.focus.left") }
    Shortcut { sequence: "Ctrl+Alt+Right"; onActivated: root.run("pane.focus.right") }
    Shortcut { sequence: "Ctrl+Alt+Up"; onActivated: root.run("pane.focus.up") }
    Shortcut { sequence: "Ctrl+Alt+Down"; onActivated: root.run("pane.focus.down") }
    Shortcut { sequence: "Ctrl+="; onActivated: root.run("client.font.increase") }
    Shortcut { sequence: "Ctrl++"; onActivated: root.run("client.font.increase") }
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
        }
    }

    // Clipboard access lives on TerminalItem; an invisible one serves the window.
    TerminalItem { id: clipboardProbe; visible: false; width: 0; height: 0 }
}
