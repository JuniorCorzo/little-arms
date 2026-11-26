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
    // Hide hosts that aren't connected from the sidebar.
    property bool sidebarOnlyOnlineHosts: false
}
