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

    // Panes. Fade: "off", "surface", "content" or "both".
    property string fadeInactivePanes: "surface"
    // "always", "hover" or "hidden".
    property string paneHeaderVisibility: "always"
    // Where minimized floating panes wait: "bottom-right", "bottom-left", "top-right", "top-left".
    property string floatingTaskbarCorner: "bottom-right"

    // Activity (the eye).
    property bool sidebarShowsActivity: false
    // "priority" or "session".
    property string activityGrouping: "priority"
    property bool showsIdleProgramsInActivity: false
    property bool showsProgramStatusInTabs: true
}
