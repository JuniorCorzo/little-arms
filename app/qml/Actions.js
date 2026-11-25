.pragma library

// Client actions, named like Rex for Mac's so init.lua, `rex do` and agents
// carry over. `keys` is display only; groups are separated by spaces
// ("Ctrl+Space H" is a leader sequence).
var list = [
    { name: "session.switch", title: "Switch Session…", category: "Session", keys: "Ctrl+Space S", page: "sessions" },
    { name: "session.new", title: "New Session", category: "Session", keys: "Ctrl+Space Shift+C" },
    { name: "session.rename", title: "Rename Session…", category: "Session", keys: "Ctrl+Space Shift+R", page: "rename-session" },
    { name: "session.next", title: "Next Session", category: "Session", keys: "Ctrl+Space Shift+N" },
    { name: "session.previous", title: "Previous Session", category: "Session", keys: "Ctrl+Space Shift+P" },

    { name: "client.tab.new", title: "New Tab", category: "Tab", keys: "Ctrl+Shift+T" },
    { name: "client.tab.close", title: "Close Tab", category: "Tab", keys: "Ctrl+Space K" },
    { name: "client.tab.rename", title: "Rename Tab…", category: "Tab", keys: "Ctrl+Space R", page: "rename-tab" },
    { name: "client.tab.next", title: "Show Next Tab", category: "Tab", keys: "Ctrl+Tab" },
    { name: "client.tab.previous", title: "Show Previous Tab", category: "Tab", keys: "Ctrl+Shift+Tab" },

    { name: "pane.split.right", title: "Split Right", category: "Pane", keys: "Ctrl+Shift+O" },
    { name: "pane.split.down", title: "Split Down", category: "Pane", keys: "Ctrl+Shift+E" },
    { name: "pane.split.left", title: "Split Left", category: "Pane", keys: "" },
    { name: "pane.split.up", title: "Split Up", category: "Pane", keys: "" },
    { name: "pane.zoom", title: "Zoom Pane", category: "Pane", keys: "Ctrl+Shift+Enter" },
    { name: "pane.close", title: "Close Pane", category: "Pane", keys: "Ctrl+Shift+W" },
    { name: "pane.focus_next", title: "Focus Next Pane", category: "Pane", keys: "" },
    { name: "pane.focus_previous", title: "Focus Previous Pane", category: "Pane", keys: "" },
    { name: "pane.focus.left", title: "Focus Pane Left", category: "Pane", keys: "Ctrl+Alt+←" },
    { name: "pane.focus.right", title: "Focus Pane Right", category: "Pane", keys: "Ctrl+Alt+→" },
    { name: "pane.focus.up", title: "Focus Pane Up", category: "Pane", keys: "Ctrl+Alt+↑" },
    { name: "pane.focus.down", title: "Focus Pane Down", category: "Pane", keys: "Ctrl+Alt+↓" },
    { name: "client.undo_close", title: "Undo Close", category: "Pane", keys: "" },

    { name: "client.font.increase", title: "Increase Font Size", category: "View", keys: "Ctrl+=" },
    { name: "client.font.decrease", title: "Decrease Font Size", category: "View", keys: "Ctrl+-" },
    { name: "client.font.reset", title: "Reset Font Size", category: "View", keys: "Ctrl+0" },
    { name: "client.theme.reload", title: "Reload Theme", category: "View", keys: "" },
];

// Subsequence match, preferring contiguous runs and word starts.
// Returns { score, indices } or null.
function match(query, text) {
    if (!query)
        return { score: 0, indices: [] };
    var q = query.toLowerCase();
    var t = text.toLowerCase();
    // A contiguous hit beats scattered letters, and a word start beats the middle.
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

function highlight(text, indices) {
    var out = "";
    var set = {};
    for (var i = 0; i < indices.length; i++)
        set[indices[i]] = true;
    for (var j = 0; j < text.length; j++) {
        var ch = text[j].replace("&", "&amp;").replace("<", "&lt;");
        out += set[j] ? "<b>" + ch + "</b>" : ch;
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
    case "r": return { name: "client.tab.rename", page: "rename-tab" };
    case "s": return { name: "session.switch", page: "sessions" };
    case "C": return { name: "session.new" };
    case "R": return { name: "session.rename", page: "rename-session" };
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

// Shorten a path the way Rex's generated titles do: ~ for home, last parts kept.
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

// A pane's title: what the program set, else "program cwd".
function displayTitle(info) {
    if (!info)
        return "";
    var program = info.program || "";
    var cwd = shortPath(info.cwd || info.pwd || "");
    if (info.title && info.title.length > 0)
        return info.title;
    return (program + " " + cwd).trim();
}

// The server names unlabeled windows "Window 0dc431e6"; treat those as unset.
function windowLabel(window) {
    var label = window && window.label ? window.label : "";
    return /^Window [0-9a-f]{6,}$/.test(label) ? "" : label;
}
