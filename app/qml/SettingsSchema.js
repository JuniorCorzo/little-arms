.pragma library

// Every client setting Little Arms shows, laid out like Rex for Mac's
// Settings window (same pages, sections and wording where they apply on
// Linux). The Settings overlay renders pages from these rows, its search
// spotlight filters them, and the command palette gets a `client.setting.*`
// command for each row that has an `action`.
//
// Row fields:
//   key       the Prefs property (Rex's settings key in camelCase)
//   page      the page id below; section is the group heading on that page
//   control   "switch", "segmented", "menu", "slider", "stepper" or "link"
//   choices   [{ id, title }] for segmented and menu controls
//   showIf    function(Prefs) returning whether the row applies right now
//   action    Rex's palette id, when Rex has one

var pages = [
    { id: "general", title: "General", icon: "settings", tint: 8 },
    { id: "interface", title: "Interface", icon: "app-window", tint: 4 },
    { id: "themes", title: "Themes", icon: "palette", tint: 5 },
    { id: "terminal", title: "Terminal", icon: "square-terminal", tint: 0 },
    { id: "notifications", title: "Notifications", icon: "bell", tint: 1 },
    { id: "server", title: "Server", icon: "server", tint: 2, file: "ServerPage.qml" },
    { id: "remoteHosts", title: "Remote Hosts", icon: "globe", tint: 6, file: "RemoteHostsPage.qml" },
    { id: "integrations", title: "Integrations", icon: "puzzle", tint: 3, file: "IntegrationsPage.qml" },
    { id: "shortcuts", title: "Shortcuts", icon: "keyboard", tint: 8, file: "ShortcutsPage.qml" },
    { id: "developer", title: "Developer", icon: "code-xml", tint: 9 },
];

var rows = [
    // General
    { key: "clientLabel", page: "general", section: "Client Info", control: "text", maxLength: 64, maxBytes: 64,
      placeholder: "This computer's name", placeholderSource: "hostName",
      title: "Label", desc: "Name this computer in client lists and for targeting it from rex commands." },

    // Interface
    { key: "cornerStyle", page: "interface", section: "Appearance", control: "segmented",
      title: "Corner style", desc: "Use Rex's soft corners, or match Hyprland's decoration:rounding.",
      choices: [{ id: "rex", title: "Rex" }, { id: "hyprland", title: "Match Hyprland" }],
      action: "client.setting.interface.appearance.corners", paletteTitle: "Corner Style" },
    { key: "toolbarLayout", page: "interface", section: "Toolbar", control: "segmented",
      title: "Toolbar layout", desc: "Place the toolbar and its tabs above or below the panes, or on the left or right of the window.",
      choices: [{ id: "above", title: "Above" }, { id: "below", title: "Below" },
                { id: "left", title: "Left" }, { id: "right", title: "Right" }],
      action: "client.setting.interface.toolbar.layout", paletteTitle: "Toolbar Layout" },
    { key: "paneHeaderVisibility", page: "interface", section: "Panes", control: "segmented",
      title: "Pane header behavior", desc: "Show the title and controls above each pane.",
      choices: [{ id: "always", title: "Always Show" }, { id: "hover", title: "Show on Hover" },
                { id: "hidden", title: "Hidden" }],
      action: "client.setting.interface.panes.headers", paletteTitle: "Pane Header Behavior" },
    { key: "sidebarVisible", page: "interface", section: "Window", control: "switch",
      title: "Show sidebar", desc: "Show the sidebar in the Left and Right toolbar layouts.",
      showIf: function (p) { return p.toolbarLayout === "left" || p.toolbarLayout === "right"; } },
    { key: "sidebarWidth", page: "interface", section: "Window", control: "slider", min: 200, max: 360, step: 4,
      unit: "px", title: "Sidebar width", desc: "How wide the sidebar is in the Left and Right toolbar layouts.",
      showIf: function (p) { return p.toolbarLayout === "left" || p.toolbarLayout === "right"; } },
    { key: "highlightFocusedPane", page: "interface", section: "Active Pane", control: "switch",
      title: "Highlight active pane edges", desc: "Highlight the edges of the focused pane, following focus.",
      action: "client.setting.interface.active_panes.active_border", paletteTitle: "Highlight Active Pane Edges" },
    { key: "fadeInactivePanes", page: "interface", section: "Active Pane", control: "menu",
      title: "Fade inactive panes", desc: "Fade unfocused pane surfaces, content, both, or neither.",
      choices: [{ id: "off", title: "Off" }, { id: "surface", title: "Surface Only" },
                { id: "content", title: "Content Only" }, { id: "both", title: "Surface & Content" }],
      action: "client.setting.interface.active_panes.fade", paletteTitle: "Fade Inactive Panes" },
    { key: "inactivePaneFadeStrength", page: "interface", section: "Active Pane", control: "slider",
      min: 0.1, max: 0.7, step: 0.05, unit: "%", title: "Fade strength",
      desc: "How far the content of unfocused panes fades.",
      showIf: function (p) { return p.fadeInactivePanes === "content" || p.fadeInactivePanes === "both"; } },
    { key: "usesInactivePaneStylesInInactiveWindows", page: "interface", section: "Active Pane", control: "switch",
      title: "Fade panes for inactive windows", desc: "Fade every pane while another window has focus, respecting the pane fade choice.",
      action: "client.setting.interface.active_panes.inactive_window", paletteTitle: "Fade Panes for Inactive Windows" },
    { key: "focusFollowsMouse", page: "interface", section: "Splits & Focus", control: "switch",
      title: "Focus follows mouse", desc: "Focus a pane by moving the pointer over it, without clicking.",
      action: "client.setting.interface.splits_focus.focus_follows_mouse", paletteTitle: "Focus Follows Mouse" },
    { key: "floatingTaskbarCorner", page: "interface", section: "Floating Windows", control: "menu",
      title: "Minimized floating windows", desc: "The corner of a tab where minimized floating windows line up.",
      choices: [{ id: "top-left", title: "Top Left" }, { id: "top-right", title: "Top Right" },
                { id: "bottom-left", title: "Bottom Left" }, { id: "bottom-right", title: "Bottom Right" }],
      paletteTitle: "Minimized Floating Windows" },
    { key: "animationStyle", page: "interface", section: "Animation", control: "segmented",
      title: "Animation style", desc: "How panes move, open and close. Off while Hyprland's animations are off.",
      choices: [{ id: "snappy", title: "Snappy" }, { id: "natural", title: "Natural" }, { id: "off", title: "Off" }],
      action: "client.setting.interface.animation.style", paletteTitle: "Animation Style" },

    // Themes
    { key: "themeSource", page: "themes", section: "Colors", control: "segmented",
      title: "Theme", desc: "Follow the current Omarchy theme, or use Rex's own dark palette.",
      choices: [{ id: "omarchy", title: "Omarchy" }, { id: "rex", title: "Rex Dark" }],
      action: "client.setting.themes.source", paletteTitle: "Theme Colors" },

    // Terminal
    { key: "fontDelta", page: "terminal", section: "Typography", control: "stepper", min: -8, max: 24,
      title: "Font size", desc: "Terminal text size. The base size comes from your Ghostty or Omarchy font settings.",
      action: "client.setting.terminal.typography.size", paletteTitle: "Terminal Font Size" },
    { key: "showsKeySequenceHints", page: "terminal", section: "Keyboard", control: "switch",
      title: "Show key sequence hints", desc: "Show the keys that can come next after the first key of a sequence, such as the Ctrl+Space leader.",
      action: "client.setting.terminal.keyboard.sequence_hints", paletteTitle: "Show Key Sequence Hints" },
    { key: "prefersGeneratedTitles", page: "terminal", section: "Titles", control: "switch",
      title: "Prefer generated titles", desc: "Show the running program and its directory instead of titles that shells set.",
      action: "client.setting.terminal.titles.prefer_generated", paletteTitle: "Prefer Generated Titles" },

    // Notifications
    { key: "showsProgramStatusInTabs", page: "notifications", section: "Program Activity", control: "switch",
      title: "Show activity in tabs", desc: "Show working dots, progress pies, and needs-attention dots on tabs when a program in them reports its status.",
      action: "client.setting.notifications.activity.tab_activity", paletteTitle: "Show Activity in Tabs" },
    { key: "showsIdleProgramsInActivity", page: "notifications", section: "Program Activity", control: "switch",
      title: "Include idle processes in activity", desc: "Keep tabs whose programs report that they're idle in the Activity list, even after you've seen them.",
      action: "client.setting.notifications.activity.idle_in_activity", paletteTitle: "Include Idle Processes in Activity" },
    { key: "activityGrouping", page: "notifications", section: "Program Activity", control: "segmented",
      title: "Group activity", desc: "List program activity by priority or by session.",
      choices: [{ id: "priority", title: "By Priority" }, { id: "session", title: "By Session" }],
      paletteTitle: "Activity Grouping" },
    { key: "showsProgramActivityNotifications", page: "notifications", needsNotifySend: true, section: "Program Activity", control: "switch",
      title: "Show system notifications", desc: "Send a desktop notification when a program reports a status while Little Arms is in the background. Clicking it opens the program's tab.",
      action: "client.setting.notifications.activity.system_notifications", paletteTitle: "Show System Notifications" },
    { key: "allowsTerminalNotifications", page: "notifications", needsNotifySend: true, section: "System Notifications", control: "switch",
      title: "Terminal notifications", desc: "Let programs send desktop notifications with OSC 9 or OSC 777.",
      action: "client.setting.notifications.macos.terminal_notifications", paletteTitle: "Terminal Notifications" },

    // Developer
    { key: "developerModeEnabled", page: "developer", section: "Developer", control: "switch",
      title: "Developer Mode", desc: "Show settings for development and debugging.",
      action: "client.setting.developer.mode.enabled", paletteTitle: "Developer Mode" },

    // Rows on custom pages, so search can find them.
    { page: "integrations", section: "Coding Agents", control: "link",
      title: "Integrate with available agents", desc: "Install Rex's skill and session hooks for Claude Code, Codex, OpenCode and Pi." },
    { page: "shortcuts", section: "Shortcuts", control: "link",
      title: "Keyboard shortcuts", desc: "Every action and the keys that run it." },
    { page: "server", section: "Rex Server", control: "link",
      title: "Server status", desc: "Whether the Rex server is running, and its version." },
    { page: "server", section: "Tailscale", control: "link",
      title: "Serve over Tailscale", desc: "Reach this server from your other devices over your tailnet." },
    { page: "remoteHosts", section: "Remote hosts", control: "link",
      title: "Remote hosts", desc: "Add, reorder and manage remote Rex hosts." },
];

function page(id) {
    for (var i = 0; i < pages.length; i++)
        if (pages[i].id === id) return pages[i];
    return null;
}

function row(key) {
    for (var i = 0; i < rows.length; i++)
        if (rows[i].key === key) return rows[i];
    return null;
}

function rowForAction(name) {
    for (var i = 0; i < rows.length; i++)
        if (rows[i].action === name) return rows[i];
    return null;
}

function visible(r, prefs) {
    return !r.showIf || r.showIf(prefs);
}

// How a value reads on the right of a palette row.
function label(key, value) {
    var r = row(key);
    if (!r) return "";
    if (r.control === "switch") return value ? "On" : "Off";
    if (r.choices) {
        for (var i = 0; i < r.choices.length; i++)
            if (r.choices[i].id === value) return r.choices[i].title;
    }
    return "";
}

// Rows whose title, description, section or page match every word.
function search(query, prefs) {
    var words = String(query).toLowerCase().split(/\s+/).filter(function (w) { return w.length > 0; });
    if (!words.length) return [];
    return rows.filter(function (r) {
        if (!visible(r, prefs)) return false;
        var p = page(r.page);
        var hay = [r.title, r.desc, r.section, p ? p.title : "", r.paletteTitle || ""].join(" ").toLowerCase();
        return words.every(function (w) { return hay.indexOf(w) >= 0; });
    });
}
