pragma Singleton
import QtCore

// Client settings that aren't the server's business (Rex keeps those in
// init.lua). Machine-written, so a plain settings file.
Settings {
    location: StandardPaths.writableLocation(StandardPaths.ConfigLocation) + "/little-arms/settings.ini"

    // Rex's toolbar layouts: "above", "below", "left" (sidebar) or "right".
    property string toolbarLayout: "left"
    property bool sidebarVisible: true
    property real sidebarWidth: 240
    // "rex" for Rex's soft corners, "hyprland" to follow decoration:rounding.
    property string cornerStyle: "rex"
    property bool highlightFocusedPane: false
    property int fontDelta: 0
    property string lastSessionId: ""
    // JSON list of session ids collapsed in the sidebar.
    property string collapsedSessions: "[]"

    // Settings window. Names follow Rex for Mac's keys; SettingsSchema.js
    // says where each one shows and what it does.
    property string clientLabel: ""                   // rex.client.label; empty for none
    property string animationStyle: "snappy"          // snappy, natural, off
    property string paneHeaderVisibility: "always"    // always, hover, hidden
    property string fadeInactivePanes: "surface"      // off, surface, content, both
    property real inactivePaneFadeStrength: 0.35      // how far an unfocused pane fades, 0..1
    property bool usesInactivePaneStylesInInactiveWindows: true
    property bool focusFollowsMouse: false
    property string floatingTaskbarCorner: "bottom-right" // top-left, top-right, bottom-left, bottom-right
    property string themeSource: "omarchy"            // omarchy, rex
    property bool showsKeySequenceHints: true
    property bool prefersGeneratedTitles: true
    property bool showsProgramStatusInTabs: true
    property bool showsIdleProgramsInActivity: false
    property string activityGrouping: "priority"      // priority, session
    property bool showsProgramActivityNotifications: true
    property bool allowsTerminalNotifications: true
    property bool developerModeEnabled: false
    property bool agentsNameSessions: false           // rex.agents.names-sessions

    // Activity (the eye): the sidebar shows it in place of the tabs.
    property bool sidebarShowsActivity: false

    // Hide hosts that aren't connected from the sidebar.
    property bool sidebarOnlyOnlineHosts: false
}
