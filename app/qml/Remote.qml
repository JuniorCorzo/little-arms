pragma Singleton
import QtQuick
import LittleArms

// Hosts and Tailscale for QML: the parsed host list, request/reply with
// callbacks, and the Tailscale sign-in flow, shared by the sidebar, palette,
// host sheet and settings pages.
QtObject {
    id: remote

    readonly property var hosts: Workspace.hostsJson ? JSON.parse(Workspace.hostsJson) : []
    readonly property var localHost: hosts.find(h => h.local) || null
    readonly property var remoteHosts: hosts.filter(h => !h.local)
    readonly property bool hasRemotes: remoteHosts.length > 0
    readonly property string rexInstallUrl: "https://www.superlogical.com/rex/docs/installation"

    // Built-in Tailscale on the local server, or null when it can't run it.
    // A call's own result shows until the next status event replaces it.
    property var tailscaleOverride: null
    readonly property var tailscale: tailscaleOverride
        || (localHost && localHost.status && localHost.status.tailscale) || null
    onLocalHostChanged: tailscaleOverride = null

    // Open the sign-in link once it exists; it can arrive after the call.
    property bool signingIn: false
    onTailscaleChanged: {
        if (signingIn && tailscale && tailscale.auth_url) {
            signingIn = false;
            Qt.openUrlExternally(tailscale.auth_url);
        }
    }

    // The host sheet lives in the main window; anything can ask for it.
    signal hostSheetRequested(var host)
    function addHost() { hostSheetRequested(null); }
    function editHost(h) { hostSheetRequested(h); }

    property int nextId: 1
    property var pending: ({})

    function host(key) { return hosts.find(h => h.key === key) || null; }

    // What to call a host in the UI. Rex says "This Mac"; we say this computer.
    function hostName(h) { return !h ? "" : h.local ? "This Computer" : (h.label || "Remote host"); }

    function stateLabel(h) {
        if (!h) return "";
        if (h.missing) return "Not installed";
        switch (h.state) {
        case "online": return "Connected";
        case "connecting": return "Connecting…";
        case "reconnecting": return "Reconnecting…";
        case "this_computer": return "This computer";
        case "duplicate": return "Same server as " + h.error;
        default: return h.error ? "Can’t connect" : "Offline";
        }
    }

    // Call a method on a host; cb(ok, result) gets the parsed reply.
    function request(hostKey, method, params, cb) {
        const id = "remote-" + (nextId++);
        if (cb) pending[id] = cb;
        Workspace.requestHost(id, hostKey, method, JSON.stringify(params || {}));
    }

    // Try an address without saving it; cb(ok, {endpoint, status} or {error}).
    function probe(address, cb) {
        const id = "remote-" + (nextId++);
        if (cb) pending[id] = cb;
        Workspace.probeHost(id, address);
    }

    property Connections replies: Connections {
        target: Workspace
        function onReply(id, ok, json) {
            const cb = remote.pending[id];
            if (!cb) return;
            delete remote.pending[id];
            let value = null;
            try { value = JSON.parse(json); } catch (e) { value = { error: json }; }
            cb(ok, value);
        }
    }

    function errorText(result) {
        const e = result && result.error ? String(result.error).replace(/^(io|protocol|websocket): /, "") : "Something went wrong";
        // "hosts.put failed: conflict (409): a host named x exists" reads better without the prefix.
        const m = e.match(/failed: [a-z_]+ \(\d+\): (.*)$/);
        return m ? m[1].charAt(0).toUpperCase() + m[1].slice(1) : e;
    }

    // Save a host to the local server's list. record carries id and unknown
    // fields from an edit, so they round-trip.
    function saveHost(record, label, address, hostId, cb) {
        const host = Object.assign({}, record || {});
        delete host.updated_at;
        delete host.source;
        host.label = label;
        // The sheet edits the first address; the host's other addresses
        // (fallbacks it was saved with elsewhere) stay as they were.
        const rest = (host.endpoints || []).slice(1).filter(e => e !== address);
        host.endpoints = [address].concat(rest);
        if (hostId) host.host_id = hostId;
        if (!host.added_from) host.added_from = "Little Arms on " + (localHost ? localHost.label : "Linux");
        request("local", "hosts.put", { host: host }, cb);
    }

    function removeHost(id, cb) { request("local", "hosts.remove", { id: id }, cb); }

    // Show a host: its first session, else a new one; reconnect if it's away.
    function openHost(h, sessions) {
        if (!h) return;
        if (h.state !== "online") { Workspace.retryHost(h.key); return; }
        const s = (sessions || []).find(x => x.host === h.key);
        if (s) Nav.switchSession(s.session_id);
        else Nav.run("session.new", { host: h.key });
    }

    function tailscaleCall(method, params, cb) {
        request("local", method, params || {}, (ok, result) => {
            if (ok && result && result.tailscale) remote.tailscaleOverride = result.tailscale;
            if (cb) cb(ok, result);
        });
    }

    // Why the last sign-in attempt failed, for Settings to show.
    property string tailscaleError: ""

    function tailscaleSignIn() {
        signingIn = true;
        tailscaleError = "";
        // A failed call disarms the pending open, so a later status update
        // can't launch a browser nobody asked for, and says what went wrong.
        const failed = result => {
            signingIn = false;
            const e = result && (result.message || result.error);
            tailscaleError = (e && (e.message || String(e))) || "Couldn't reach Tailscale";
        };
        const go = () => tailscaleCall("server.tailscale.login", {}, (ok, result) => {
            if (!ok) { failed(result); return; }
            // The status change above may have opened it already.
            const url = result.tailscale ? result.tailscale.auth_url : "";
            if (url && signingIn) { signingIn = false; Qt.openUrlExternally(url); }
        });
        if (!tailscale || tailscale.state === "disabled")
            tailscaleCall("server.tailscale.enable", { allow_tailnet_members: false, hostname: Workspace.defaultTailscaleHostname || undefined }, (ok, result) => { if (ok) go(); else failed(result); });
        else
            go();
    }
}
