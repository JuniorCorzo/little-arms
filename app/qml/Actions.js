.pragma library
.import "Programs.js" as Programs
.import "SettingsSchema.js" as Schema

// Client actions, named like Rex for Mac's so init.lua, `rex do` and agents
// carry over. Keys are our Linux defaults, derived from Rex's (Ctrl+Shift
// where Rex uses Cmd). `keys` is display only; a space separates the steps of
// a sequence ("Ctrl+Space H"). `page` opens a palette page instead of running;
// `setting` shows the current value on the right like Rex's settings rows.
var list = [
    { name: "session.switch", title: "Change Session…", category: "Session", keys: "Ctrl+Shift+K", page: "sessions" },
    { name: "session.rename", title: "Rename Session", category: "Session", keys: "", page: "rename-session" },
    { name: "client.tab.rename", title: "Rename Tab", category: "Tab", keys: "", page: "rename-tab" },
    { name: "session.new", title: "New Session", category: "Session", keys: "Ctrl+Shift+N" },
    { name: "client.tab.new", title: "New Tab", category: "Tab", keys: "Ctrl+Shift+T" },
    { name: "client.tab.previous", title: "Show Previous Tab", category: "Tab", keys: "Ctrl+Shift+Tab" },
    { name: "client.tab.next", title: "Show Next Tab", category: "Tab", keys: "Ctrl+Tab" },
    { name: "client.tab.close", title: "Close Tab", category: "Tab", keys: "" },
    { name: "session.next", title: "Next Session", category: "Session", keys: "" },
    { name: "session.previous", title: "Previous Session", category: "Session", keys: "" },
    { name: "session.close", title: "Close Session", category: "Session", keys: "" },

    { name: "pane.split.right", title: "Split Right", category: "Pane", keys: "Ctrl+Shift+D" },
    { name: "pane.split.down", title: "Split Down", category: "Pane", keys: "Ctrl+Shift+E" },
    { name: "pane.split.left", title: "Split Left", category: "Pane", keys: "" },
    { name: "pane.split.up", title: "Split Up", category: "Pane", keys: "" },
    { name: "pane.zoom", title: "Zoom Pane", category: "Pane", keys: "Ctrl+Shift+Enter" },
    { name: "pane.float", title: "Float Pane", category: "Pane", keys: "Ctrl+Alt+Enter" },
    { name: "pane.new_floating", title: "New Floating Pane", category: "Pane", keys: "" },
    { name: "pane.minimize_floating", title: "Minimize Floating Window", category: "Pane", keys: "Ctrl+Alt+M" },
    { name: "pane.minimize_all_floating", title: "Minimize All Floating Windows", category: "Pane", keys: "Ctrl+Alt+Shift+Enter" },
    { name: "pane.move.left", title: "Move Pane Left", category: "Pane", keys: "Ctrl+Alt+Shift+←" },
    { name: "pane.move.right", title: "Move Pane Right", category: "Pane", keys: "Ctrl+Alt+Shift+→" },
    { name: "pane.move.up", title: "Move Pane Up", category: "Pane", keys: "Ctrl+Alt+Shift+↑" },
    { name: "pane.move.down", title: "Move Pane Down", category: "Pane", keys: "Ctrl+Alt+Shift+↓" },
    { name: "pane.close", title: "Close Pane", category: "Pane", keys: "Ctrl+Shift+W" },
    { name: "pane.balance", title: "Balance Splits", category: "Pane", keys: "" },
    { name: "pane.reset", title: "Reset Terminal", category: "Pane", keys: "" },
    { name: "pane.focus_next", title: "Focus Next Pane", category: "Pane", keys: "" },
    { name: "pane.focus_previous", title: "Focus Previous Pane", category: "Pane", keys: "" },
    { name: "pane.focus.left", title: "Focus Pane Left", category: "Pane", keys: "Ctrl+Alt+←" },
    { name: "pane.focus.right", title: "Focus Pane Right", category: "Pane", keys: "Ctrl+Alt+→" },
    { name: "pane.focus.up", title: "Focus Pane Up", category: "Pane", keys: "Ctrl+Alt+↑" },
    { name: "pane.focus.down", title: "Focus Pane Down", category: "Pane", keys: "Ctrl+Alt+↓" },
    { name: "client.undo_close", title: "Undo Close", category: "Pane", keys: "Ctrl+Shift+Z" },

    { name: "client.sidebar.toggle", title: "Toggle Sidebar", category: "View", keys: "Ctrl+Shift+/" },
    { name: "client.sidebar.activity.toggle", title: "Toggle Activity", category: "View", keys: "Ctrl+." },
    { name: "client.sidebar.activity.by_session", title: "Show Activity by Session", category: "View", keys: "" },
    { name: "client.sidebar.activity.by_priority", title: "Show Activity by Priority", category: "View", keys: "" },
    { name: "client.tab_style.toggle", title: "Switch Tab Layout", category: "View", keys: "Ctrl+Shift+S" },
    { name: "client.settings", title: "Settings…", category: "Settings", keys: "Ctrl+," },
    { name: "client.font.increase", title: "Increase Font Size", category: "View", keys: "Ctrl+=" },
    { name: "client.font.decrease", title: "Decrease Font Size", category: "View", keys: "Ctrl+-" },
    { name: "client.font.reset", title: "Reset Font Size", category: "View", keys: "Ctrl+0" },
    { name: "client.theme.reload", title: "Reload Theme", category: "View", keys: "" },

    { name: "client.host.connect", title: "Connect to Host…", category: "Hosts", keys: "", page: "hosts" },
    { name: "client.host.add", title: "Add Remote Host…", category: "Hosts", keys: "" },
    { name: "client.host.reconnect", title: "Reconnect", category: "Hosts", keys: "", when: "away" },
    // `when` keeps a command out of the palette until it applies.
    { name: "server.tailscale.enable", title: "Turn On Tailscale", category: "Tailscale", keys: "", when: "tailscale-off" },
    { name: "server.tailscale.login", title: "Sign In to Tailscale…", category: "Tailscale", keys: "", when: "tailscale-login" },
    { name: "server.tailscale.copy_address", title: "Copy Tailscale Address", category: "Tailscale", keys: "", when: "tailscale-serving" },
    { name: "server.tailscale.disable", title: "Turn Off Tailscale", category: "Tailscale", keys: "", when: "tailscale-on" },
    { name: "server.tailscale.logout", title: "Sign Out of Tailscale", category: "Tailscale", keys: "", when: "tailscale-account" },
];

// Choices for the setting pages: one per choice setting in SettingsSchema.js
// ("setting:<key>"), plus the older names menus still open.
var pages = {};
(function () {
    for (var i = 0; i < Schema.rows.length; i++) {
        var r = Schema.rows[i];
        if (r.key && r.choices)
            pages["setting:" + r.key] = { title: r.paletteTitle || r.title, setting: r.key, choices: r.choices };
    }
    pages["toolbar-layout"] = pages["setting:toolbarLayout"];
    pages["corner-style"] = pages["setting:cornerStyle"];
})();

function settingLabel(key, value) {
    return Schema.label(key, value);
}

// Subsequence match, preferring a contiguous hit and word starts.
// Returns { score, indices } or null.
function match(query, text) {
    if (!query)
        return { score: 0, indices: [] };
    var q = query.toLowerCase();
    var t = text.toLowerCase();
    var at = t.indexOf(q);
    if (at >= 0) {
        var hit = [];
        for (var k = 0; k < q.length; k++)
            hit.push(at + k);
        var wordStart = at === 0 || t[at - 1] === " ";
        return { score: 100 + q.length * 3 + (wordStart ? 20 : 0), indices: hit };
    }
    var indices = [];
    var score = 0;
    var ti = 0;
    var last = -2;
    for (var qi = 0; qi < q.length; qi++) {
        var c = q[qi];
        if (c === " ")
            continue;
        var found = t.indexOf(c, ti);
        if (found < 0)
            return null;
        score += (found === last + 1) ? 3 : 1;
        if (found === 0 || t[found - 1] === " ")
            score += 2;
        indices.push(found);
        last = found;
        ti = found + 1;
    }
    return { score: score, indices: indices };
}

function escapeHtml(s) {
    return String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
}

// Highlight matched characters in a blue-ish tint, the way Rex marks them.
function highlight(text, indices, color) {
    var out = "";
    var set = {};
    for (var i = 0; i < indices.length; i++)
        set[indices[i]] = true;
    for (var j = 0; j < text.length; j++) {
        var ch = escapeHtml(text[j]);
        out += set[j] ? (color ? "<font color=\"" + color + "\">" + ch + "</font>" : "<b>" + ch + "</b>") : ch;
    }
    return out;
}

// Map a key pressed after the Ctrl+Space leader to an action, mirroring
// Omarchy's tmux config (~/.config/tmux/tmux.conf).
function leaderAction(text) {
    switch (text) {
    case "h": return { name: "pane.split.down" };
    case "v": return { name: "pane.split.right" };
    case "x": return { name: "pane.close" };
    case "z": return { name: "pane.zoom" };
    case "c": return { name: "client.tab.new" };
    case "k": return { name: "client.tab.close" };
    case "r": return { page: "rename-tab" };
    case "s": return { page: "sessions" };
    case "C": return { name: "session.new" };
    case "R": return { page: "rename-session" };
    case "K": return { name: "session.close" };
    case "P": return { name: "session.previous" };
    case "N": return { name: "session.next" };
    case "?": return { name: "client.palette.toggle" };
    }
    if (text >= "1" && text <= "9")
        return { name: "client.tab.goto", args: { index: parseInt(text) } };
    return null;
}

var leaderHints = [
    { key: "h", label: "Split down" },
    { key: "v", label: "Split right" },
    { key: "x", label: "Close pane" },
    { key: "z", label: "Zoom" },
    { key: "c", label: "New tab" },
    { key: "k", label: "Close tab" },
    { key: "r", label: "Rename tab" },
    { key: "1–9", label: "Go to tab" },
    { key: "s", label: "Sessions" },
    { key: "C", label: "New session" },
    { key: "R", label: "Rename session" },
    { key: "P / N", label: "Prev / next session" },
];

// Shorten a path the way Rex's generated titles do: ~ for home.
function shortPath(path) {
    if (!path)
        return "";
    var p = String(path).replace(/^file:\/\/[^/]*/, "");
    p = p.replace(/^\/home\/[^/]+/, "~");
    var parts = p.split("/");
    if (parts.length > 4)
        p = parts[0] + "/…/" + parts.slice(-2).join("/");
    return p;
}

// Titles shells set on their own ("ryan@host:~/src", "zsh") say less than
// Rex's generated "program directory" title, so those give way to it.
// Settings > Terminal > Titles: when off, a title the shell set wins too.
var preferGenerated = true;

function isGenericTitle(title, program) {
    if (!preferGenerated)
        return false;
    return /^[\w.-]+@[\w.-]+[:\s]/.test(title) || title === program || /^-?(zsh|bash|fish|sh|nu)$/.test(title);
}

// A pane's title: what a program set on purpose ("✳ Claude Code"), else
// Rex's generated "program cwd" ("zsh ~/src").
function displayTitle(info) {
    if (!info)
        return "";
    var program = info.program || "";
    var title = info.title || "";
    if (title && !isGenericTitle(title, program))
        return title;
    var cwd = shortPath(info.cwd || info.pwd || "");
    var generated = (Programs.displayName(program, title) + " " + cwd).trim();
    return generated || title;
}

// The server names unlabeled windows "Window 0dc431e6"; treat those as unset.
function windowLabel(window) {
    var label = window && window.label ? window.label : "";
    return /^Window [0-9a-f]{6,}$/.test(label) ? "" : label;
}

function tabTitle(window, blocks) {
    return windowLabel(window) || displayTitle(blocks[window.focused_block_id]) || "shell";
}

// Every setting with a Rex palette id becomes a palette command: switches
// flip, choices open a page, and the rest open Settings at their page.
(function () {
    for (var i = 0; i < Schema.rows.length; i++) {
        var r = Schema.rows[i];
        if (!r.action) continue;
        var entry = { name: r.action, title: r.paletteTitle || r.title, category: "Settings", keys: "" };
        if (r.control === "switch" || r.choices) entry.setting = r.key;
        if (r.choices) entry.page = "setting:" + r.key;
        list.push(entry);
    }
})();
