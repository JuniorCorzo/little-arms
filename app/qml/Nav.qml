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
    // A switch is on its way in (Main sets it). Clicking the tab still shown
    // then is a move too: back to it.
    property bool pending: false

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
    // A key that just picked something (Enter in a picker) and is still
    // held: its repeats mustn't reach the terminal the pick shows.
    // The user has done something in the window (typed, clicked a pane, run
    // an action): what's shown is their choice, worth remembering.
    property bool engaged: false
    // Number of open ContextMenus; while > 0, window-level shortcuts defer to
    // the menu's own shortcut handling.
    property int openMenus: 0
    // True while Settings > Shortcuts is capturing a chord, so global chords
    // like Ctrl+Shift+P and Ctrl+, are recorded instead of triggering.
    property bool recordingShortcut: false
    signal keyHeld(int key, int scan)
    function holdKey(key, scan) { keyHeld(key, scan || 0); }
    function run(name, args) { actionRequested(name, args || {}); }
}
