import QtQuick
import LittleArms
import "../Actions.js" as Actions

// Settings > Shortcuts: matches Rex for Mac's filter bar, categorized actions,
// interactive Record Shortcut buttons, and Reset All Defaults.
Flickable {
    id: page
    signal navigate(string pageId)
    property string filter: ""
    property string recordingAction: ""
    onRecordingActionChanged: Nav.recordingShortcut = recordingAction !== ""
    Component.onDestruction: Nav.recordingShortcut = false

    readonly property var overrides: {
        try { return JSON.parse(Prefs.customShortcuts || "{}"); }
        catch (e) { return {}; }
    }
    readonly property bool hasOverrides: Object.keys(overrides).length > 0

    readonly property var claimedChords: {
        const m = {};
        for (const k in overrides) {
            const ck = Actions.chordKey(overrides[k]);
            if (ck) m[ck] = k;
        }
        return m;
    }

    function effectiveKeys(actionName, defaultKeys) {
        if (actionName && Object.prototype.hasOwnProperty.call(overrides, actionName))
            return overrides[actionName];
        if (defaultKeys && claimedChords[Actions.chordKey(defaultKeys)])
            return "";
        return defaultKeys || "";
    }
    function setOverride(actionName, chord) {
        const next = Object.assign({}, overrides);
        const ck = Actions.chordKey(chord);
        if (ck) {
            for (const other in next) {
                if (other !== actionName && Actions.chordKey(next[other]) === ck)
                    delete next[other];
            }
        }
        next[actionName] = chord;
        Prefs.customShortcuts = JSON.stringify(next);
    }
    function resetOverride(actionName) {
        const next = Object.assign({}, overrides);
        delete next[actionName];
        Prefs.customShortcuts = JSON.stringify(next);
    }
    function resetAll() {
        recordingAction = "";
        Prefs.customShortcuts = "{}";
    }

    function formatKeyEvent(event) {
        const key = event.key;
        if (key === Qt.Key_Control || key === Qt.Key_Shift || key === Qt.Key_Alt || key === Qt.Key_Meta)
            return "";
        const isFnKey = key >= Qt.Key_F1 && key <= Qt.Key_F12;
        const hasPrimaryMod = !!(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier));
        const shiftNav = !!(event.modifiers & Qt.ShiftModifier)
            && (key === Qt.Key_PageUp || key === Qt.Key_PageDown || key === Qt.Key_Insert);
        // Reject bare keys and Shift-only letters/F-keys so recording never
        // hijacks text entry or TUI function keys, while still allowing
        // Shift+PgUp/PgDown/Insert for scrollback and selection paste.
        if (!hasPrimaryMod && !shiftNav) return "";
        const parts = [];
        if (event.modifiers & Qt.ControlModifier) parts.push("Ctrl");
        if (event.modifiers & Qt.AltModifier) parts.push("Alt");
        if (event.modifiers & Qt.ShiftModifier) parts.push("Shift");
        if (event.modifiers & Qt.MetaModifier) parts.push("Meta");
        const map = {};
        map[Qt.Key_Return] = "Return"; map[Qt.Key_Enter] = "Enter";
        map[Qt.Key_Tab] = "Tab"; map[Qt.Key_Backtab] = "Tab";
        map[Qt.Key_Space] = "Space"; map[Qt.Key_Backspace] = "Backspace";
        map[Qt.Key_PageUp] = "PgUp"; map[Qt.Key_PageDown] = "PgDown";
        map[Qt.Key_Home] = "Home"; map[Qt.Key_End] = "End"; map[Qt.Key_Insert] = "Insert";
        map[Qt.Key_Left] = "Left"; map[Qt.Key_Right] = "Right";
        map[Qt.Key_Up] = "Up"; map[Qt.Key_Down] = "Down";
        map[Qt.Key_Comma] = ","; map[Qt.Key_Less] = ",";
        map[Qt.Key_Period] = "."; map[Qt.Key_Greater] = ".";
        map[Qt.Key_Slash] = "/"; map[Qt.Key_Question] = "/";
        map[Qt.Key_Backslash] = "\\"; map[Qt.Key_Bar] = "\\";
        map[Qt.Key_Semicolon] = ";"; map[Qt.Key_Colon] = ";";
        map[Qt.Key_Apostrophe] = "'"; map[Qt.Key_QuoteDbl] = "'";
        map[Qt.Key_QuoteLeft] = "`"; map[Qt.Key_AsciiTilde] = "`";
        map[Qt.Key_Equal] = "="; map[Qt.Key_Plus] = "=";
        map[Qt.Key_Minus] = "-"; map[Qt.Key_Underscore] = "-";
        map[Qt.Key_BracketLeft] = "["; map[Qt.Key_BraceLeft] = "[";
        map[Qt.Key_BracketRight] = "]"; map[Qt.Key_BraceRight] = "]";
        map[Qt.Key_Exclam] = "1"; map[Qt.Key_At] = "2"; map[Qt.Key_NumberSign] = "3";
        map[Qt.Key_Dollar] = "4"; map[Qt.Key_Percent] = "5"; map[Qt.Key_AsciiCircum] = "6";
        map[Qt.Key_Ampersand] = "7"; map[Qt.Key_Asterisk] = "8"; map[Qt.Key_ParenLeft] = "9";
        map[Qt.Key_ParenRight] = "0";
        let name = map[key] || "";
        if (!name && key >= Qt.Key_A && key <= Qt.Key_Z) name = String.fromCharCode(key);
        else if (!name && key >= Qt.Key_0 && key <= Qt.Key_9) name = String.fromCharCode(key);
        else if (!name && isFnKey) name = "F" + (key - Qt.Key_F1 + 1);
        if (!name) return "";
        parts.push(name);
        return parts.join("+");
    }

    readonly property var groups: {
        const f = filter.trim().toLowerCase();
        const out = [];
        const at = {};
        const add = (category, name, title, defaultKeys, recordable) => {
            const keys = recordable ? page.effectiveKeys(name, defaultKeys) : defaultKeys;
            const hay = (title + " " + keys + " " + category + " " + (name || "")).toLowerCase();
            if (f && hay.indexOf(f) < 0) return;
            if (!(category in at)) {
                at[category] = out.length;
                out.push({ title: category, rows: [] });
            }
            out[at[category]].rows.push({
                name: name || "",
                title: title,
                keys: keys,
                defaultKeys: defaultKeys || "",
                recordable: recordable,
                overridden: recordable && Object.prototype.hasOwnProperty.call(page.overrides, name)
            });
        };
        for (const a of Actions.list)
            add(a.category, a.name, a.title.replace(/…$/, ""), a.keys || "", true);
        add("Tab", "", "Go to Tab 1–9", "Alt+1–9", false);
        add("Session", "", "Go to Session 1–9", "Alt+Shift+1–9", false);
        add("Pane", "", "Paste Primary Selection", "Shift+Insert", false);
        for (const h of Actions.leaderHints)
            add("Leader (Ctrl+Space)", "", h.label, "Ctrl+Space " + h.key.replace(/ \/ /g, "/"), false);
        return out;
    }

    contentHeight: column.implicitHeight + 40
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    // Key capture while recording a shortcut. Accepting ShortcutOverride
    // stops global ApplicationShortcuts (like Ctrl+Shift+P and Ctrl+,) from
    // firing before Keys.onPressed records them.
    Item {
        id: recorder
        focus: page.recordingAction !== ""
        onActiveFocusChanged: if (!activeFocus && page.recordingAction) page.recordingAction = ""
        Keys.onShortcutOverride: event => {
            if (page.recordingAction) event.accepted = true;
        }
        Keys.onPressed: event => {
            if (!page.recordingAction) return;
            event.accepted = true;
            if (event.key === Qt.Key_Escape) {
                page.recordingAction = "";
                return;
            }
            if ((event.key === Qt.Key_Backspace || event.key === Qt.Key_Delete) && event.modifiers === Qt.NoModifier) {
                page.setOverride(page.recordingAction, "");
                page.recordingAction = "";
                return;
            }
            const chord = page.formatKeyEvent(event);
            if (chord) {
                page.setOverride(page.recordingAction, chord);
                page.recordingAction = "";
            }
        }
    }

    Column {
        id: column
        x: 24
        y: 18
        width: page.width - 48
        spacing: 16

        Row {
            width: parent.width
            spacing: 8
            Rectangle {
                width: page.hasOverrides ? parent.width - resetAllBtn.width - 8 : parent.width
                height: 30
                radius: Style.r(8)
                color: Style.t.field
                border.width: 1
                border.color: filterInput.activeFocus ? Qt.alpha(Style.t.accent, 0.8) : Style.t.cardBorder
                Icon {
                    id: glass
                    name: "search"
                    size: 13
                    color: Style.t.textTertiary
                    anchors.left: parent.left
                    anchors.leftMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                }
                TextInput {
                    id: filterInput
                    anchors.left: glass.right
                    anchors.leftMargin: 7
                    anchors.right: clearBtn.left
                    anchors.rightMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    color: Style.t.text
                    font.family: Style.uiFont
                    font.pixelSize: 13
                    clip: true
                    onTextChanged: page.filter = text
                    Text {
                        visible: !filterInput.text
                        text: "Filter Shortcuts…"
                        color: Style.t.textPlaceholder
                        font: filterInput.font
                    }
                }
                Icon {
                    id: clearBtn
                    visible: !!filterInput.text
                    name: "circle-x"
                    size: 14
                    color: Style.t.textTertiary
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    MouseArea { anchors.fill: parent; anchors.margins: -4; onClicked: filterInput.text = "" }
                }
            }
            SettingButton {
                id: resetAllBtn
                visible: page.hasOverrides
                anchors.verticalCenter: parent.verticalCenter
                text: "Reset All"
                onClicked: page.resetAll()
            }
        }

        Text {
            width: parent.width
            text: "A shortcut recorded here takes priority over defaults. Search for a key, such as ctrl+k, to see everything bound to it. Click any button and press a modifier chord to bind it, or Backspace to clear."
            color: Style.t.textSecondary
            font.family: Style.uiFont
            font.pixelSize: 11
            wrapMode: Text.Wrap
            renderType: Text.NativeRendering
        }

        Repeater {
            model: page.groups
            delegate: SettingGroup {
                id: group
                required property var modelData
                title: modelData.title
                Repeater {
                    model: group.modelData.rows
                    delegate: SettingRow {
                        id: sRow
                        required property var modelData
                        readonly property bool recording: page.recordingAction !== "" && page.recordingAction === modelData.name
                        title: modelData.title
                        minHeight: 38
                        Row {
                            spacing: 6
                            IconButton {
                                visible: sRow.modelData.overridden && !sRow.recording
                                anchors.verticalCenter: parent.verticalCenter
                                implicitWidth: 22; implicitHeight: 22; iconSize: 12; icon: "rotate-ccw"
                                onClicked: page.resetOverride(sRow.modelData.name)
                            }
                            Rectangle {
                                id: keyBtn
                                width: sRow.modelData.recordable ? Math.max(136, keyLabel.implicitWidth + 24)
                                                                 : Math.max(64, keyLabel.implicitWidth + 20)
                                height: 24
                                radius: Style.r(6)
                                color: sRow.recording ? Qt.alpha(Style.t.accent, 0.25)
                                     : sRow.modelData.keys ? Style.t.field
                                     : Qt.alpha(Style.t.field, 0.55)
                                border.width: 1
                                border.color: sRow.recording ? Style.t.accent
                                            : btnArea.containsMouse && sRow.modelData.recordable ? Style.t.popoverBorder
                                            : Style.t.cardBorder
                                Text {
                                    id: keyLabel
                                    anchors.centerIn: parent
                                    text: sRow.recording ? "Press shortcut…"
                                        : sRow.modelData.keys ? sRow.modelData.keys
                                        : "Record Shortcut"
                                    color: sRow.recording ? Style.t.text
                                         : sRow.modelData.keys ? Style.t.text
                                         : Style.t.textTertiary
                                    font.family: Style.uiFont
                                    font.pixelSize: 11
                                    font.weight: sRow.modelData.keys || sRow.recording ? Font.Medium : Font.Normal
                                    renderType: Text.NativeRendering
                                }
                                MouseArea {
                                    id: btnArea
                                    anchors.fill: parent
                                    enabled: sRow.modelData.recordable
                                    hoverEnabled: true
                                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onClicked: {
                                        page.recordingAction = sRow.recording ? "" : sRow.modelData.name;
                                        if (page.recordingAction) recorder.forceActiveFocus();
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
