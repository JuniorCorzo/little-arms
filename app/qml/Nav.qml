pragma Singleton
import QtQuick
import LittleArms

// Moving to another tab or session. Every way of doing it comes through
// here, so the window can hold the keyboard until the new tab shows:
// Rex's view arrives a moment later, and keys typed in between mustn't
// reach the tab being left.
QtObject {
    // `windowId` is the tab expected to show, or "" when only the session
    // (or "some other tab") is known.
    signal switching(string sessionId, string windowId)

    function focusWindow(sessionId, windowId) {
        switching(sessionId, windowId);
        Workspace.focusWindow(sessionId, windowId);
    }
    function switchSession(sessionId) {
        switching(sessionId, "");
        Workspace.switchSession(sessionId);
    }
    // Making a tab or session shows it, so buttons and menus run these
    // through the window too (Main's `run`), the way their shortcuts do.
    signal actionRequested(string name, var args)
    function run(name, args) { actionRequested(name, args || {}); }
}
