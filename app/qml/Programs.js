.pragma library
.import "Glyphs.js" as Glyphs

// Which of Rex's program glyphs stands for a pane, and how its tile looks.

// Process names that don't match a glyph's name, mirroring Rex for Mac.
var aliases = {
    "nvim": "neovim", "vi": "vim", "view": "vim", "gvim": "vim",
    "claude-code": "claude", "claude code": "claude",
    "python2": "python", "python3": "python", "ipython": "python", "pip": "python", "pip3": "python",
    "npx": "node", "npm": "node", "bunx": "bun", "uvx": "uv",
    "cargo": "rust", "rustc": "rust", "rustup": "rust",
    "kubectl": "kube", "kubectx": "kube", "kubens": "kube", "kak": "kakoune",
    "emacsclient": "emacs", "psql": "postgres", "sqlite3": "sqlite", "redis-cli": "redis",
    "gcc": "clang", "g++": "clang", "cc": "clang", "c++": "clang", "clang++": "clang", "make": "clang", "gmake": "clang",
    "cursor-agent": "cursor", "agent": "cursor", "jjui": "jj", "lazygit": "git", "gitui": "git", "tig": "git",
    "gh": "github", "glab": "gitlab", "wrangler": "cloudflare", "cloudflared": "cloudflare",
    "docker-compose": "docker", "lazydocker": "docker", "btm": "top", "gtop": "top", "gotop": "top",
    "tail": "log", "less": "log", "jupyter-lab": "jupyter", "jupyter-console": "jupyter",
    "nix-shell": "nix", "nix-build": "nix", "nix-env": "nix", "kiro-cli": "kiro", "agy": "antigravity",
    "iex": "elixir", "elixirc": "elixir", "mix": "elixir", "go": "go", "gofmt": "go",
    "ssh": "shell-curl", "curl": "shell-curl", "wget": "shell-curl", "man": "shell-manual",
    "tailscale": "tailscale", "rex": "rex", "helix": "hx", "llama": "llama-cpp", "llama-server": "llama-cpp",
    "subl": "sublime", "zed": "zed-delta", "terraform": "terraform", "tofu": "terraform",
};

var shells = { "zsh": true, "bash": true, "fish": true, "sh": true, "nu": true, "dash": true, "ksh": true, "tcsh": true, "elvish": true, "xonsh": true };

// Tiles with their own colors; everything else sits on the neutral tile.
var brands = {
    "claude": { tile: "#d97757", glyph: "#ffffff" },
    "codex": { tile: "#f4f4f4", glyph: "#111111" },
};

function exists(name) {
    return Glyphs.mono[name] !== undefined || Glyphs.color.indexOf(name) >= 0;
}

// Claude Code names its process after its version ("2.1.332") and marks its
// title with a spinner glyph, so look at both.
function glyphFor(program, title) {
    var p = String(program || "").toLowerCase().replace(/^-/, "");
    var t = String(title || "");
    // The title only counts when the process could be Claude Code (unknown,
    // or the node it runs on): a shell titled "* Build output" is a shell.
    if (/^\d+\.\d+\.\d+$/.test(p) || p === "claude" || aliases[p] === "claude")
        return "claude";
    if ((!p || p === "node") && (/^[✳✶✻✽✢·*]\s/.test(t) || /claude code/i.test(t)))
        return "claude";
    if (!p || shells[p])
        return "terminal";
    if (aliases[p])
        return aliases[p];
    var base = p.replace(/[0-9.]+$/, "");
    if (exists(p))
        return p;
    if (aliases[base])
        return aliases[base];
    if (exists(base))
        return base;
    return "terminal";
}

function isMono(name) {
    return Glyphs.mono[name] !== undefined;
}

function monoUrl(name, color) {
    var svg = Glyphs.mono[name];
    return svg ? "data:image/svg+xml;utf8," + encodeURIComponent(svg.split("{{c}}").join(color)) : "";
}

// The distinct glyphs of a tab's panes, focused pane first, for the stack.
function stackFor(blockIds, focusedId, blocks) {
    var ids = (blockIds || []).slice();
    var at = ids.indexOf(focusedId);
    if (at > 0) {
        ids.splice(at, 1);
        ids.unshift(focusedId);
    }
    var seen = {};
    var out = [];
    for (var i = 0; i < ids.length; i++) {
        var info = blocks[ids[i]] || {};
        var g = glyphFor(info.program, info.title);
        if (seen[g])
            continue;
        seen[g] = true;
        out.push(g);
    }
    return out;
}

// A tab's block ids, from either a sessions entry or a full window view.
function windowBlockIds(window) {
    if (!window)
        return [];
    if (window.block_ids)
        return window.block_ids;
    var out = [];
    var layers = window.layers || [];
    // Minimized floating panes count, as they do in the sessions list: a
    // pane waiting for you still marks its tab while it's tucked away.
    for (var i = 0; i < layers.length; i++) {
        var blocks = layers[i].blocks || [];
        for (var j = 0; j < blocks.length; j++)
            out.push(blocks[j].block_id);
    }
    return out;
}

function tabGlyphs(window, blocks) {
    return stackFor(windowBlockIds(window), window ? window.focused_block_id : "", blocks || {});
}

// How Rex names well-known programs in generated titles ("Codex ~").
var names = {
    "claude": "Claude Code", "codex": "Codex", "opencode": "OpenCode", "gemini": "Gemini",
    "copilot": "Copilot", "cursor": "Cursor", "amp": "Amp", "goose": "Goose", "crush": "Crush",
    "kiro": "Kiro", "droid": "Droid", "kimi": "Kimi", "grok": "Grok",
};

function displayName(program, title) {
    var g = glyphFor(program, title);
    return names[g] || String(program || "");
}
