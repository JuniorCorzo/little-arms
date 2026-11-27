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
}
