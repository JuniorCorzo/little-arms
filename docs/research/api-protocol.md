# Rex server API and connection model: client implementer's reference

For Little Arms, the native Linux desktop client. Written against **API revision 23** (live server:
`rex` 0.1.0-snapshot.2629, `server.status.api_revision = 23`, no `api_min_revision`, so it speaks 0..23).

Already understood and **not re-documented here**: the control WebSocket (`GET /api/control`,
subprotocol `rex.control.v1`, hello/welcome, request/response/event + `seq`, `reconnect_token`,
ping schedule, close codes) and data WebSockets (`GET /api/data`, HELLO/RESUME/WELCOME/REJECT,
terminal stream = Ghostty snapshot + VT bytes + `ESC _ rex1;<nonce>;<json> ESC \`). See
server llms.txt §"The Control Connection" and §"Data Connections" (lines 197–705).

## Sources and conventions

| Tag | Source |
| --- | --- |
| `[llms §X]` | `~/Work/little-arms-research/api/server-llms.txt` (served by the live server at `/llms.txt`), section X |
| `[api.json]` | `~/Work/little-arms-research/api/api.json` (`GET /api/help`): `methods[].input_schema/output_schema` |
| `[bcl]` | live `rex api call block_creator.list` (creator flavors, option schemas, block event schemas) |
| `[cli]` | https://www.superlogical.com/rex/docs/reference/cli |
| `[modes]` | https://www.superlogical.com/rex/docs/linux/server-modes |
| `[remote]` | https://www.superlogical.com/rex/docs/linux/remote-access |
| `[login]` | https://www.superlogical.com/rex/docs/linux/login-server |
| `[shared]` | https://www.superlogical.com/rex/docs/linux/shared-server |
| `[install]` | https://www.superlogical.com/rex/docs/linux/installation |
| `[upgrade]` | https://www.superlogical.com/rex/docs/linux/upgrading |
| `[win]` | https://www.superlogical.com/rex/docs/windows/running |
| `[bin]` | **Inferred** from strings / Go struct tags in `/usr/bin/rex` (or the Rex.app binary in `rex-dmg/work/Rex.strings`). Not in any published doc. Verify before relying on it. |
| `[live]` | Output of a read-only command against the local server |

Schema notation: `field (type, required)`. A field not marked required is omitted from results when
it has no value [llms §Method Reference]. "Treat unknown X as Y" rules are the server's own and
are binding on clients.

Helper scripts written for this: `scripts/dedup_ref.py` (compress the method reference),
`scripts/schema_flat.py` (flatten JSON Schemas: `python3 -I scripts/schema_flat.py api/api.json method <names>`
or `python3 -I scripts/schema_flat.py <bcl.json> events <creator>`).

---

## 1. Data model

### 1.1 IDs and labels

- IDs are `kind:<uuid>`, never change, never reused: `session:…`, `window:…`, `layer:…`,
  `split:…`, `block:…`, `client:…`, `host:…` [llms §How Rex Is Organized].
- Short ID = last 6 hex digits; `target.resolve` accepts 4–32 trailing hex digits [llms §target.resolve].
- Labels: session/window/block up to 128 chars, no control characters, trimmed; empty restores a
  default (`quiet-meadow`-style for sessions, `Window 89abcdef`, `Block 89abcdef`). New blocks start
  labeled with the flavor short name (`shell`). Client labels: ≤ 64 bytes [llms §session.set_*_label, §client.set_label].

### 1.2 Session view (`session.view`, and `view` inside `session.attach` / `session.bootstrap`)

Source: [llms §session.attach] (the fullest field list), [llms §session.view].

```
SessionView
- revision (integer, required)         monotonically +1 per change; jumps ahead after a server restore.
                                       Compare only within one session; keep the highest.
- session_id (string|null, required)
- label (string)
- active_window_id (string|null)       omitted when the session has no windows
- windows (array of Window|null)       in tab order

Window
- window_id (string|null, required)
- label (string)
- focused_block_id (string|null)       receives typing while the window is active; omitted if none
- zoomed_block_id (string|null)        the FOCUSED block, if zoomed. If == tiled_zoomed_block_id, it is the
                                       tiled zoom; otherwise it is a floating-layer block: draw over the whole
                                       window IN FRONT of every layer.
- tiled_zoomed_block_id (string|null)  the tiled layer's zoomed block, if any; draw over whole window BEHIND
                                       floating layers. Focus may be on it or in a floating layer.
- layers (array of Layer, required)    back to front; layers[0] is the tiled layer (fills the window)

Layer
- layer_id (string|null, required)     stable; the tiled layer keeps its id even when its layout empties
- kind (string, required)              'tiled' | 'floating'   (unknown -> draw as 'floating')
- bounds ([x,y,w,h] numbers, required) fractions of the window's width/height
- state (string)                       'minimized' = don't draw (blocks keep running); omitted = normal
                                       (unknown -> normal). Only floating layers can be minimized.
- layout (LayoutNode|null, required)   null when the layer is empty
- blocks (array of Block, required)    in layout order

LayoutNode                             exactly one of block_id / split is set
- rect ([x,y,w,h] numbers, required)   fractions of the WINDOW (not of the parent node)
- block_id (string|null)
- split (Split|null)

Split
- split_id (string|null, required)     stable while the split exists; match splits across views
- direction (string, required)         'horizontal' = before LEFT / after RIGHT;
                                       'vertical'   = before ABOVE / after BELOW  (unknown -> horizontal)
- ratio (number, required)             fraction for `before`, 0<r<1
- before (LayoutNode, required)        left/top
- after (LayoutNode, required)         right/bottom

Block (in a view)
- block_id (string|null, required)
- label (string)
- creator_name (string)                e.g. com.superlogical.terminal
- flavor (string)                      e.g. com.superlogical.terminal.shell
- host_id (string)                     == local server.status.host_id  => block sees your files; else remote
- owner (string|null)                  client_id of owner; omitted when unowned
```

Notes [llms §session.view]:
- The view holds only blocks placed in a window. Detached blocks appear only in `session.list_blocks`.
- The view is structure, not content (read content via block methods / data streams).
- Both zooms can be on at once; layouts keep their normal sizes under a zoom.
- Layout order (used by focus_next/prev): tiled layout first (`before` before `after`), then floating
  layers back to front.

Block as `session.list_blocks` / `session.describe_block` report it adds [llms §session.list_blocks]:
- `placement` (string, required): `'placed'` | `'detached'` (unknown → detached)
- `window_id` (string|null): omitted when detached
- `label` is required there. List is sorted by `block_id`.

`session.describe_block` also returns `api` (same shape as a creator's `api` in `block_creator.list`).

### 1.3 Example (server's own example + live values)

The live server had 0 sessions and this task was read-only, so no live `session.view` exists. The
view below is the server's own example from `api.json` (`session.view.response_example`), trimmed; the
`server_status` object is the live `rex api call server.status` [live].

```json
{
  "client_id": "client:<uuid>",
  "server_status": {
    "pid": 3004748,
    "instance_id": "66f17c85-d8e7-4179-b8d9-b25df96f3244",
    "host_id": "3c4273f3-fb43-4df6-bbdd-5857ffef1ca7",
    "started_at": "2026-11-25T19:32:07.384374214Z",
    "exit_empty": false,
    "session_count": 0,
    "tailscale": {"state": "disabled", "allow_tailnet_members": false},
    "api_revision": 23,
    "config": {"generation": 1, "hash": ""},
    "listeners": [
      {"endpoint": "unix:///run/user/1000/rex/server.sock",
       "addresses": ["/run/user/1000/rex/server.sock"],
       "transport": "unix", "admission": "peer_credentials", "primary": true},
      {"endpoint": "login-server:///run/user/1000/rex/login-server.sock",
       "addresses": ["/run/user/1000/rex/login-server.sock"],
       "transport": "unix", "admission": "login_server"}
    ]
  },
  "attach_all": {"sessions": [{"session_id": "session:<uuid>", "label": "work"}]},
  "selected_session": {
    "session": {"session_id": "session:<uuid>", "label": "work"},
    "view": {
      "revision": 7,
      "session_id": "session:<uuid>",
      "label": "work",
      "active_window_id": "window:<uuid>",
      "windows": [{
        "window_id": "window:<uuid>",
        "label": "editor",
        "focused_block_id": "block:…cde1",
        "layers": [{
          "layer_id": "layer:<uuid>",
          "kind": "tiled",
          "bounds": [0, 0, 1, 1],
          "layout": {
            "rect": [0, 0, 1, 1],
            "split": {
              "split_id": "split:<uuid>", "direction": "horizontal", "ratio": 0.5,
              "before": {"rect": [0, 0, 0.5, 1], "block_id": "block:…cde1"},
              "after":  {"rect": [0.5, 0, 0.5, 1], "block_id": "block:…cde2"}
            }
          },
          "blocks": [
            {"block_id": "block:…cde1", "label": "shell",
             "creator_name": "com.superlogical.terminal",
             "flavor": "com.superlogical.terminal.shell",
             "host_id": "3c4273f3-…", "owner": "client:<uuid>"},
            {"block_id": "block:…cde2", "label": "logs",
             "creator_name": "com.superlogical.terminal",
             "flavor": "com.superlogical.terminal.shell",
             "host_id": "3c4273f3-…", "owner": "client:<uuid>"}
          ]
        }]
      }]
    }
  },
  "data_tickets": [
    {"session_id": "session:<uuid>", "block_id": "block:…cde1", "data_ref_id": "terminal",
     "subprotocol": "rex.data.terminal.v1", "ticket": "AAECAwQFBgcICQoLDA0ODw", "expires_in_ms": 60000}
  ]
}
```

A floating layer looks like `{"layer_id": "layer:…", "kind": "floating", "bounds": [0.1, 0.1, 0.6, 0.5],
"state": "minimized"?, "layout": {...}, "blocks": [...]}` and follows the tiled layer in `layers`.

### 1.4 Server status (`server.status`, also `session.bootstrap.server_status`) [llms §server.status]

- `pid` (int, req), `instance_id` (string, req; new value = new server process → resend scripts,
  refetch keymap), `host_id` (string; omitted without state dir), `started_at` (RFC 3339, req),
  `exit_empty` (bool, req; true = autostarted, stops ~10 s after last session+connection),
  `session_count` (int, req), `tailscale` (TailscaleStatus, only if server can run it),
  `api_revision`, `api_min_revision` (int; omitted = 0), `config` ({`generation` int req, `hash`}),
  `listeners` (array; rev ≥ 12): `endpoint` (req), `addresses`, `transport` (req: unix|named_pipe|tcp|tailscale),
  `admission` (peer_credentials|anonymous|tailscale_owner|tailscale_identified|login_server), `primary` (bool).

`server.version`: `rex_version` (req), `platform` (req, e.g. linux_arm64), `commit`, `built_at`,
`dirty` (req), `api_revision`, `api_min_revision`.

### 1.5 Client and principal

```
Client                                    (client.list, client.inspect, client_joined/changed events)
- client_id (string, required)            stable across reconnects
- info (object)                           self-reported, for display only
  - kind: app|cli|agent|other   - platform: macos|ios|linux|windows|freebsd|web|other
  - name (≤256 B)  - version (≤256 B)  - label
- principal (Principal, required)         server-determined identity
- connected_at (RFC 3339, required)       first connect; unchanged on reconnect
- connection_state: connected|lost        (missing/unknown -> connected)
- connection_lost_at (string|null)        only while lost
- session_ids (array|null)                sessions attached via session.attach/bootstrap, sorted

Principal
- kind (required): peer | windows_peer | tailscale | anonymous   (unknown: show by name)
- transport (required): unix | named_pipe | tcp | tailscale      (login server passes through)
- display (required): "uid 501", "alice@example.com" (display only; compare uid/sid/user_id)
- remote_addr, uid, gid, pid (peer/windows_peer), sid (windows_peer),
  user_id, login_name, node, tags (tailscale; any tag => a machine, not a person),
  path (array: 'tailscale' | 'tailnet' | 'tailnet-serve' | 'login-server', troubleshooting)
```

`session.list_clients` items: `client_id`, `principal`, `info`, `connected_at` (attach time),
`connection_state`, `connection_lost_at`. Lost clients stay listed up to 60 s.

Live `server.whoami` [live]:
`{"principal":{"kind":"peer","transport":"unix","display":"uid 1000","remote_addr":"@","uid":1000,"gid":1000,"pid":3084099},"account":"ryan"}`

### 1.6 Creators and flavors (`block_creator.list`) [llms §block_creator.list], [bcl]

```
Creator
- name, title, description (required), host_id
- flavors[]: name (short), flavor (full, use in layouts), title, description, options_schema
- api: { events: {name: JSONSchema}, methods: {short: {description, input_schema, output_schema,
         actions[]: {name, title, description, category, keywords, args (fixed values), repeats}}}}
- features (array|null)   none defined yet
```

Live creators [bcl] (all with host_id `3c4273f3-…`):

| Creator | Flavors | Methods | Events |
| --- | --- | --- | --- |
| `com.superlogical.terminal` | `.shell` | blob_read, clear*, clipboard_read, download_begin, format, input_mode, list_dir, modes, ports, process, program_status, pwd, reset*, resize, set_theme, size, title, upload_begin, write | bell, child_exited, clipboard_written, desktop_notification, ports_changed, process_changed, program_status_changed, program_status_removed, progress_report, pwd_changed, selection_copied, size_changed, title_changed, url_clicked |
| `com.superlogical.tunnel` | `.dial`, `.listen` | info | connection_requested |
| `com.superlogical.fs` | `.fs` | download_begin, upload_begin | - |
| `com.superlogical.onboarding` | `.onboarding` | set_step, state | step_changed |

`*` = also an action (`com.superlogical.terminal.clear` "Clear Terminal", `…reset` "Reset Terminal", category Pane).

Terminal `shell` options [bcl]: `shell` (string; `'none'` = exec command directly), `command`
(string[]), `args` (deprecated), `login` (bool, default true), `interactive` (bool), `cwd` (string),
`path_prepend` (string[]), `size` ({`columns`, `rows` required, `cell_width_px`, `cell_height_px`};
default 80×24), `theme` (set_theme shape), `initial_input` (string, typed verbatim), `exit`
({`on_completion` bool default true, `quick_exit_threshold_ms` default 250}). Unknown options are refused.

Tunnel options [bcl]: `dial {host (req), port (req), client_address}`; `listen {address (default 127.0.0.1), port (req; 0 = pick), client_target}`.
fs options: `{working_dir}` (default home). onboarding: `{step}`.

### 1.7 Layout *input* (create calls) [llms §session.new_split], [api.json]

Used by `session.create.initial_windows[].layout`, `session.new_window.layout`,
`session.new_split.layout`, `session.new_layer.layout`. Schema in api.json is just `object`; the
shape is in prose:

```json
{"block": {"flavor": "com.superlogical.terminal.shell", "options": {"cwd": "~/src"}, "label": "shell"}}
{"split": {"direction": "horizontal", "ratio": 0.5,
           "before": {"block": {...}}, "after": {"split": {...}}}}
```

`ratio` optional (default 0.5, must be 0<r<1). Result `block_ids` are in layout order (before
then after). Bounds inputs accept `[x,y,w,h]` or `{x,y,w,h}` (the object form is legacy); w,h > 0,
must fit in the window [api.json `session.float_block.bounds`].

---

## 2. Event catalog

Envelope (already known): `{"type":"event","seq":N,"payload":{"type":<name>,"payload":{...}}}`.
Session events arrive as `type: "session_event"`, `payload: {session_id, event: {type, payload}}`.
Block events arrive as session event `block_event` `{block_id, creator_name, name, payload}`.
Skip unknown event types [llms §Events].

Legend for the **GUI** column: **must** = required to keep the view correct; **should** = expected
UX; **opt** = optional.

### 2.1 Which connection gets what [llms §Events table]

| Attached with | Receives |
| --- | --- |
| nothing | `keymap_changed`, `hosts_changed`, `client_call_requested`, `client_perform_requested`, `client_prompt_requested`, `client_prompt_ended` (for prompts this client shows) |
| `session.attach` | + every event of that session (incl. `block_event`) + its `session_destroyed` |
| `attach_all`/`bootstrap` `event_scope:"session"` | + `session_created`, `session_destroyed`, `session_moved`, `tailscale_status_changed`, every session's events **except** `block_event` (attached sessions still send theirs) |
| `event_scope:"all"` | + `block_event` from every session, `client_joined`, `client_left`, `client_changed`, `client_performed`, `client_script_events_dropped` |

A GUI should `session.bootstrap` with `event_scope:"session"` (or `"all"` if it shows a client
list / block badges for sessions it isn't attached to).

### 2.2 Server-wide events [llms §Event Reference]

| Event | Payload | GUI |
| --- | --- | --- |
| `session_created` | `session {session_id, label}` (as session.list). Sent only once all initial windows exist. Also sent when `client.undo_close` revives a session. | **must** (session list) |
| `session_destroyed` | `session_id`. Last event for it (except `client_script_events_dropped`). Reaches attached + attach_all connections. | **must** |
| `session_moved` | `session_id`, `before_session_id` (omitted = now last) | **must** (session order) |
| `hosts_changed` | `hash` → call `hosts.list` unless your hash matches | should |
| `keymap_changed` | `generation` (int), `hash` → re-call `client.keymap` unless hash (+ instance_id) matches | **must** |
| `tailscale_status_changed` | full TailscaleStatus (see §3.17) | opt (settings UI) |
| `event_dropped` | `event_type`, `session_id?`, `block_id?`, `creator_name?`, `block_event_name?`, `size` → refetch what it would have changed (session view, or server-wide state) | **must** |
| `client_call_requested` | `call_id`, `server` (id you gave in `client.action.servers`), `method`, `args?` → make the call, `client.reply` (always) | must if you pass `servers` |
| `client_perform_requested` | `call_id`, `action`, `args?`, `origin?` (empty = api), `session_id?`, `block_id?` (unchecked), `requester {client_id, info?, principal}` → perform, `client.reply` quickly | **must** (if you declare actions) |
| `client_prompt_requested` | `call_id`, `action?`, `prompt{kind: input|pick, title, placeholder?, value?, confirm?, multiple?, allow_other?, items?[{id,title,subtitle?,icon?,detail?,selected?}]}`, `timeout_ms` → show; `client.reply` | **must** for kind=app (rev ≥ 17) |
| `client_prompt_ended` | `call_id`, `reason`: answered \| timeout \| cancelled (close for any reason) | **must** |
| `client_joined` | `client` (Client); scope all; not on reconnect | opt |
| `client_left` | `client_id` (closed, or lost > 60 s); scope all | opt |
| `client_changed` | `client` (label/actions/info changed); scope all | opt |
| `client_performed` | `client_id`, `action`, `requester`, `outcome`: performed\|refused\|failed\|timeout (unknown → failed), `error? {code,message}`; scope all | opt |
| `client_script_events_dropped` | `session_id`, `client_id`, `event_name` | opt (only with `client.set_script`) |

Prompt item `icon` names: document, folder, branch, terminal, code, server, database, package,
globe, link, person, tag, clock, star, gear, plus (unknown → generic).

### 2.3 Session events (inside `session_event`) [llms §Event Reference]

| Event | Payload | GUI |
| --- | --- | --- |
| `session_view_changed` | `revision` (int). May arrive **out of order**: refetch `session.view` only if > held revision. | **must** |
| `active_window_changed` | `window_id?` (omitted = no windows) | must (or rely on view) |
| `window_created` | `window_id`, `label` | must (or rely on view) |
| `window_closed` | `window_id` (incl. last block closing / moving / detaching; not on session destroy) | must (or rely on view) |
| `window_label_changed` | `window_id`, `label` (full, default if removed) | must (or rely on view) |
| `session_label_changed` | `label` | **must** (session list label) |
| `block_created` | `block_id` (may not be placed yet) | opt |
| `block_closed` | `block_id`. API calls naming it fail from now. For `undoable` closes it arrives up to ~1 min later; **follow the view, not this event, for which panes to show**. | **must** (tear down data stream, caches) |
| `block_owner_changed` | `block_id`, `owner?`, `previous?`, `reason`: create\|take\|request\|disown\|lost\|disconnect\|restore (ignore unknown) | **must** (sizing, see §3.6) |
| `block_event` | `block_id`, `creator_name?`, `name`, `payload?` (see §2.4) | **must** |
| `creator_changed` | none → re-call `block_creator.list` | should |
| `client_connected` | `client_id`, `principal`, `connected_at` | opt (presence) |
| `client_connection_changed` | `client_id`, `principal`, `connection_state` (connected\|lost), `connection_lost_at?` | opt |
| `client_disconnected` | `client_id`, `principal` | opt |

Ordering guarantee: `window_created`, `window_closed`, `window_label_changed`,
`active_window_changed`, `session_label_changed` arrive **before** the `session_view_changed` for the
same change [llms §session.view]. Labels: `session.set_label` → `session_label_changed` then
`session_view_changed`; same for windows. Owner change of a placed block also emits one
`session_view_changed` (view shows owners).

Simplest correct GUI strategy: treat `session_view_changed` (and `event_dropped`) as "refetch view
if revision higher", apply the cheap events directly for snappiness, and let the view win.

### 2.4 Block events (`block_event.name`, schemas from [bcl])

#### `com.superlogical.terminal`

| `name` | `payload` | GUI |
| --- | --- | --- |
| `title_changed` | `title` (req), `owner? {pid, name}` (coalesced; newest always sent) | **must** (pane/tab title) |
| `pwd_changed` | `pwd` (req; `file://` URL for OSC 7, plain path for OSC 9/1337; unchecked), `owner? {pid,name}` | should |
| `bell` | none (bursts may coalesce) | should |
| `desktop_notification` | `title` (req; empty for OSC 9), `body` (req). OSC 9 / OSC 777. Client decides how to show. | should |
| `progress_report` | `state` (req): set\|indeterminate\|pause\|error\|remove; `progress?` 0–100 (OSC 9;4; coalesced) | should |
| `program_status_changed` | `id` (req; "" = root), `record` (req, full replacement, see §3.15), `reason` (req; "report") | should |
| `program_status_removed` | `ids` (req, non-empty; "" = root), `reason`: clear\|child_exited\|reset\|prompt\|foreground\|evicted | should |
| `clipboard_written` | `text?` (omitted if empty or too large), `id?` (copy id for clipboard_read), `bytes?` → put on the **client's** clipboard (OSC 52) | **must** |
| `selection_copied` | `text?`, `id?` (blob id), `bytes?` → user finished a mouse selection; put on clipboard | **must** |
| `url_clicked` | `url` (req, verbatim) → open it (server never does) | **must** |
| `ports_changed` | full `ports` reply: `status`, `ports[]`, `processes[]`, `truncated?`, `id?`; **replace** your list | should |
| `process_changed` | `generation` (req), `foreground` (req; Process\|null), `ancestors?`; also sent on program start and whenever a client starts receiving output | opt |
| `size_changed` | `columns`, `rows`, `cell_width_px`, `cell_height_px` (req), `owner` (req; client whose size was applied, null = server), `principal?` (who called resize) | should |
| `child_exited` | `exit_code` (req; -1 if none), `error?`. If the terminal closes on exit, it closes after this. | should |

Process object (process_changed, ports.processes): `pid`, `user_id` (req), `user`, `name` (req),
`path`, `invoked_path`, `argv0` (≤256 B; other argv never returned), `script`, `cwd`. Label rule:
first of `script`, `argv0`, `name`.

#### `com.superlogical.tunnel`

| `name` | `payload` | GUI |
| --- | --- | --- |
| `connection_requested` | `ref` (req; data_ref for `data.connect` with `rex.data.bytes.v1`), `peer` (req, ip:port), `client` (req; the owner; **only that client answers**, within 30 s) | must if you run `-R` forwards |

#### `com.superlogical.onboarding`

`step_changed`: `generation` (req), `step` ("" = first step).

---

## 3. Methods by client feature

`[O]` marks methods that run **in order** per connection (see §6.1). Everything else is concurrent.
Errors: branch on `error.code` (bad_request, not_found, method_not_found, session_not_found,
conflict, not_supported, refused, client_unavailable, too_large, revision_too_low, timeout,
internal), fall back to `status` [llms §Errors].

Block methods are called as `<creator>.<method>` with `{"session_id", "block_id", "args": {...}}`
and return the method's own result [llms §Calling Block Methods].

### 3.1 Connect and bootstrap

1. Open control WS, hello with `api_revision: 23`, `client: {kind: "app", platform: "linux", name: "Little Arms", version, label?}` (hello < 512 B, uncompressed).
2. First request: **`session.bootstrap`** [llms §session.bootstrap]

   Args: `event_scope` (req: `session`\|`all`), `preferred_session_id?`, `attach_session_ids?`
   (string[]; set ⇒ attach exactly these, `selected_session` null; `[]` attaches none),
   `data_tickets?` (≤ 8 of `{creator_name (req), data_ref_id (req), subprotocol?}`).

   Result: `client_id` (req), `server_status` (req, = server.status), `attach_all {sessions[]}` (req),
   `selected_session` (`{session, view}` or null), `attached_sessions?` (`[{session, view}]` in
   request order; destroyed ones omitted), `data_tickets?` (`[{session_id, block_id, data_ref_id,
   subprotocol?, ticket, expires_in_ms}]` for every **visible** block matching an entry).

   Use `data_tickets: [{"creator_name":"com.superlogical.terminal","data_ref_id":"terminal","subprotocol":"rex.data.terminal.v1"}]`
   to avoid one `data.connect` round trip per pane.
   If bootstrap fails: close the connection, reconnect, retry (part may have applied).
3. Apply result, then queued/arriving events with `seq` > response `seq`.

Related: `session.attach {session_id}` → `{client_id, view}` (idempotent; returns fresh view),
`session.attach_all {event_scope}` → `{sessions}`, `session.detach {session_id}` → `{}` (owned
blocks pass to the next in line; no-op if not attached), `session.list` → `{sessions[{session_id,label}]}`
(creation order unless moved), `session.view {session_id}`, `session.list_blocks`,
`session.describe_block {session_id, block_id}`, `session.list_clients`, `client.list
{session_id?, kinds?}`, `server.status`, `server.version`, `server.whoami → {principal, account?}`,
`help.all` (= `GET /api/help`), `session.help {session_id}`.

`data.connect {session_id, block_id, data_ref_id, subprotocol?}` → `{ticket, expires_in_ms}`.
Needs `session.attach`/`bootstrap` (not attach_all). Terminal: `data_ref_id:"terminal"`,
`subprotocol:"rex.data.terminal.v1"`. Server only checks `data_ref_id` well-formedness; a block
without that source closes the data WS 1008 after handshake [llms §data.connect].

Sessions: `session.create {label?, initial_windows?[{window_label?, layout}]}` →
`{session_id, initial_windows[{window_id, block_ids, revision}]}` (does **not** attach; blocks start
unowned → attach then `own_block`); `session.destroy {session_id, undoable?}` → `{}` (needs any
attachment incl. attach_all); `session.move {session_id, before_session_id?}` → `{}`.

### 3.2 Layout editing

All take `session_id` (req) and return `revision` unless noted.

| Method | Args | Result / notes |
| --- | --- | --- |
| `session.new_split` [O] | `anchor_id?` (block **or split** id; split ⇒ new blocks span that subtree; layer's top split ⇒ span whole layer), `window_id?` (use its focused block; not with anchor_id), `direction` (req: horizontal\|vertical), `side` (req: before\|after), `ratio?` (before's share, default 0.5), `layout` (req), `focus?` (default false) | `anchor_id`, `block_ids`, `split_ids` (anchor split first, then layout's), `revision`. All-or-nothing. A new split doesn't end a zoom; without `focus` new blocks hide behind a zoom. |
| `session.new_window` [O] | `window_label?`, `layout` (req), `focus?` (default **true**) | `window_id`, `block_ids`, `revision`. First block focused. |
| `session.new_layer` [O] | `window_id?` (default active), `bounds` (req), `layout` (req), `focus?` (default false) | `layer_id`, `block_ids`, `revision`. New layer is frontmost. |
| `session.new_block` | `flavor` (req), `options?`, `label?` | `block_id`, `revision` (unchanged). Detached; caller becomes owner if attached. Place with `move_block`. |
| `session.move_block` [O] | `block_id` (req; placed or detached), `anchor_block_id` (req; placed), `direction?` (default horizontal), `side?` (default after), `ratio?` | `created_split_id`, `removed_split_id?`, `revision`. Cross-window/layer OK; focus follows a focused block. Emptied floating layers are removed, emptied windows closed. |
| `session.swap_blocks` [O] | `block_id`, `other_block_id` | `revision`. Only the two blocks move; splits/ratios/ids unchanged; zoom follows its block. |
| `session.resize_pane` | `direction` (req), `before_block_id`, `after_block_id`, `ratio` (req, no default, 0<r<1) | `revision`. Server finds the innermost split in `direction` with before on the left/top and after on the right/bottom (blocks needn't touch). **Always** bumps revision. |
| `session.zoom_block` [O] | `block_id?` (focuses it + activates window) **or** `window_id?` (its focused block; focus unchanged), `zoom?` (true/false/omit=toggle) | `block_id`, `zoomed`, `revision`. Changes the zoom of the layer kind the block is in. |
| `session.float_block` [O] | `block_id` (must be in tiled layout), `bounds` (req) | `layer_id`, `revision`. Ends tiled zoom if it was that block. Focus unchanged. |
| `session.resize_layer` | `layer_id` (floating), `bounds` | `revision` (move/resize). |
| `session.raise_layer` / `session.lower_layer` | `layer_id`, `relative_layer_id?` | `revision`. Never behind the tiled layer. |
| `session.set_layer_state` [O] | `layer_id`, `state` (req: normal\|minimized), `focus?` (raise + focus + activate in one revision; needs normal + non-empty) | `revision`. Can't minimize the last visible panes. |
| `session.close_layer` [O] | `layer_id` (floating only) | `revision`. Closes its blocks. |
| `session.detach_block` [O] | `block_id` | `revision`. Keeps running, leaves window (window/layer close if emptied). |
| `block.close` [O] | `block_id` **xor** `window_id` (its focused block), `keep_last?`, `undoable?` (send when a person closed it) | `block_id`, `revision`. Waits behind earlier focus-changing requests. |
| `session.close_window` [O] | `window_id?` (default active), `undoable?` | `revision`. Next window (or previous if last) becomes active. |
| `session.move_window` [O] | `window_id`, `before_window_id?` (omit = end) | `revision` (tab reorder). |
| `session.transfer_window` [O] | `window_id` (req), `to_session_id` (req, ≠ source), `before_window_id?`, `focus?` (default false) | `revision` (source), `to_revision` (dest). Same IDs; source sends `window_closed` + `block_closed`×N, dest `block_created`×N + `window_created`. **Data streams end; reopen via the destination session.** Caller owns blocks if attached to dest. Programs keep old `REX_SESSION`. |

"Detach" in the GUI sense = `session.detach_block` (park a pane) vs `session.detach` (stop
attaching to a session).

### 3.3 Focus

All [O], all return `revision`:
`session.focus_block {block_id}` (also activates its window), `session.focus_window {window_id}`,
`session.focus_direction {direction: left|right|up|down, wrap?}` (geometric over all layers;
ties → frontmost; older servers always wrap), `session.focus_next_pane/previous_pane {wrap?}`
(layout order), `session.focus_next_window/previous_window {wrap?}`.

Zoom interplay: moving focus to another tiled block ends the tiled zoom; a floating zoom ends when
focus moves to any other block; a tiled zoom survives focus moving into a floating layer.

`focus_history.reverse` [O] `{session_id?, not_session_id?, window_id?, not_window_id?, cursor?}` →
`{reversed (req), cursor?, session_id?, window_id?, block_id?}`. History is per **principal**, across
sessions; result may name a session you aren't showing (switch to it).

### 3.4 Labels

`session.set_label {session_id, label?}`, `session.set_window_label {session_id, window_id, label?}`,
`session.set_block_label {session_id, block_id (req), label?}` → `{revision}` (detached block:
no event, revision unchanged). `client.set_label {label}` → `{}` (≤ 64 B; empty removes; can also be
sent in hello).

### 3.5 Ownership, terminal size, theme (multi-client sizing)

The model [llms §session.own_block], [llms §com.superlogical.terminal.resize/size/set_theme]:

- A terminal has **one size** (cols×rows + cell px) and one default-color theme. When attached
  clients disagree, **the block follows its owner**. Ownership confers nothing else.
- Every client may call `com.superlogical.terminal.resize {columns, rows, cell_width_px?, cell_height_px?}`
  (1–65535; send both cell dims or neither) and `set_theme {foreground?, background?, cursor?, palette?["idx=RRGGBB"], scheme?: light|dark}`.
  The request **applies at once if the caller owns the block or nobody does**; otherwise the server
  stores it as that client's *desired* size/theme and applies it when that client becomes owner.
- `com.superlogical.terminal.size` → `{columns, rows, cell_width_px, cell_height_px (req), owner
  (string|null, req), desired[{client_id, columns, rows, updated_at}] (newest first, owner included)}`.
- Size changes reach clients three ways: `resize` APC in the data stream (`cols`, `rows`,
  `cell_width_px`, `cell_height_px`, `owner`; one right after the snapshot, then on each change; an
  owner change alone sends none), the `size_changed` block event, and `theme` APC for colors.
- `session.own_block [O] {session_id, block_ids? (omit/empty = all in session), mode?: take|request (default take)}`
  → `{blocks[{block_id, owner}]}`. `take` = owner now; `request` = owner only if unowned. Both put the
  caller **in line**. When the owner disowns/detaches/loses its connection, the block passes to the
  most recent connected claimant in line, all `take`s ahead of all `request`s. An owner whose
  connection drops gets its blocks back on reconnect (`reason: restore`) unless ownership changed
  meanwhile.
- `session.disown_block [O] {session_id, block_ids?}` → `{blocks[{block_id, owner}]}`.
- Both require `session.attach`/`bootstrap` attachment (attach_all → `bad_request`). Any bad id →
  `bad_request`, nothing changes.
- Creator of a block (attached caller of new_split/new_window/new_layer/new_block) is its owner
  (`reason: create`). `session.create`'s initial blocks start unowned.

Recommended GUI policy:
1. On attach, `own_block {mode:"request"}` for all blocks (don't steal from a client the user is using
   elsewhere); on user interaction with a pane (focus/typing) or an explicit "take control",
   `own_block {block_ids:[b], mode:"take"}`.
2. Always send `resize` with your pane's grid + cell metrics whenever your pane geometry/font
   changes, and `set_theme` with your theme, even when not owner (it's stored as desired).
3. Render using the size from the stream's `resize` APC (authoritative). If it differs from your
   pane's grid (you're not owner), letterbox/clip and show "sized by <owner client label>"
   (`client.inspect`/`client.list` for the label).

### 3.6 Input: `client.key` vs `block.event`

**`client.key` [O]**; give Lua key bindings first chance [llms §client.key]:

```
args: session_id (req), block_id? (default: session's focused block, read once before Lua runs),
      prefix? (string[] earlier keys of a sequence, e.g. ["ctrl+b"]),
      key (req): KeyEvent
KeyEvent
- key (string, req)                 physical key, W3C KeyboardEvent.code in snake_case: key_a, digit_1,
                                    arrow_left, numpad_enter, f1..f25, shift_left, meta_left, ... (full
                                    enum in [api.json client.key]); otherwise 'unidentified'
- mods (string, req)                '+'-joined in this order: shift, ctrl, alt, super, caps_lock, num_lock,
                                    shift_side, ctrl_side, alt_side, super_side ('_side' = right-hand key
                                    held; lock names = lock is on). '' = none
- consumed_mods (string, req)       mods the layout used to produce text (subset of mods)
- text (string, req)                text typed; '' for arrows/modifiers
- unshifted_codepoint (int, req)    codepoint without shift (layout-aware bindings match on it); 0 = none
- composing (bool, req)             part of an unfinished composition (dead key / IME)
- action (string, req)              press | release | repeat
result: handled (bool, req)  true = a Lua function took it; no block received it
```

Rules: key → this client's `client.set_script` Lua functions → config-file functions → block.
Only keys bound to Lua functions reach Lua, only on press/repeat. `client.keymap` reports those as
bindings to the pseudo-action **`client.key.forward`**: send exactly those keys (and the sequences
ending in them, with `prefix`) to `client.key`; send everything else via `block.event` or
`client.key` (both fine; `client.key` is simpler). The server keeps **no state between keys**: the
client must buffer a sequence and send its last key with `prefix`. Prefix keys never reach the block.
Lua handler limit 5 s.

**`block.event` [O]** `{session_id, block_id (req), event {type (req), payload?}}` → `{}`; goes
straight to the block (Lua never sees it); ordered with `client.key` [llms §block.event].

| `type` | `payload` | Source |
| --- | --- | --- |
| `key` | KeyEvent (same object as `client.key.key`) | [llms] names the type; shape = Go `sdk/block/input.KeyEvent` shared with client.key [bin] |
| `paste` | `{"text": "..."}` | [llms §block.event] |
| `focus` | `{"action": "in"}` \| `{"action": "out"}` | [llms §block.event] |
| `mouse` | see below | **[bin] only** |
| `wheel` | see below | **[bin] only** |

**Mouse and wheel payloads are not in the published docs or api.json** (block.event's `payload` is
typed `any`). Recovered from Go struct tags in `/usr/bin/rex` (`sdk/block/input`) and the Swift
`MouseEvent`/`WheelEvent` types in Rex.app [bin]:

```
mouse payload
- action   (string)  "press" | "release" | "motion"                 ("What happened: press, release, or motion.")
- button   (string)  "left" | "right" | "middle" | "four" … "eleven" | "unknown"
                     ("Usually unknown for motion. See buttons.")
- buttons  (object|null)  buttons held AFTER this event, each mapped to true, e.g. {"left": true};
                     motion with a button held is a drag; null = none
- x        (int)     cell column, 0 at the block's left edge
- y        (int)     cell row, 0 at the block's top edge
- pixel    ({x, y}|null)  position in pixels from the block's top-left ("Pixels from the left/top edge"),
                     null when only the cell is known
- mods     (string)  same encoding as KeyEvent.mods (Go type input.Mods)

wheel payload
- delta_x    (number)  sideways, in delta_mode units; positive = right
- delta_y    (number)  vertical; positive = scroll DOWN
- delta_z    (number)  third axis, for devices that have one
- delta_mode (string)  "pixel" | "line" | "page"
- x, y       (int)     cell column/row as for mouse
- pixel      ({x, y}|null)
- mods       (string)
```

Required-ness of these fields is unknown; send all of them. Server-side errors seen in the binary:
`unknown mouse button %q`, `unknown mouse action %q`, `decoding mouse action`, `decoding focus action`.
The server does mouse selection and link hit-testing itself (it emits `selection_copied` and
`url_clicked`), and decides whether to forward mouse reports to the program (see `modes`:
`mouse_format_sgr`, `mouse_alternate_scroll`, etc. appear as mode names [bin]). **Verify with a
throwaway session before shipping** (e.g. `rex api describe block.event` won't help; send a malformed
payload and read the `bad_request` message).

Text entry alternatives: `com.superlogical.terminal.write {data}` → `{bytes_written}` types raw
bytes (escape sequences allowed), but it is **unordered** with respect to `client.key`/focus changes;
use `block.event paste` or `client.key` for interactive input.

### 3.7 Actions: performing, offering, answering

**Performing**; `client.action [O]` [llms §client.action]:

```
args: action (req)    name without a dot = init.lua rex.action; with a dot = block action/method
                      (com.superlogical.terminal.reset). Client actions (pane.split) CAN'T be sent here (not_found).
      args?           object; must be omitted for block actions (fixed args); method args for block methods
      origin?         key | palette | api (default); 'script' -> bad_request
      session_id?     required for block actions/methods; must be attached
      block_id?       default focused block (requires session_id)
      servers?        [{name (unique, non-empty), id (non-empty)}] other servers this client is connected to
      server?         name from servers that holds session_id/block_id (then no dotted names)
result: result?, client_actions (req)[{action, args?}] -> perform each like a key binding (ignore unknown),
        ordered_after? (id of the previous ordered request on this connection)
```

Init.lua actions may run 30 s; reload mid-run → `conflict`. When an action calls `rex.server(name)`
you receive `client_call_requested`; make the call on that server and `client.reply` within 10 s.

**Offering actions to others**: declare them in `client.keymap {actions: [...]}` (fields: `name`
(req), `kind` ("client"), `title`, `description`, `category`, `keywords`, `args` (JSON Schema),
`repeats`). The server keeps the list for `client.inspect` and for argument validation of
`client.perform`. Other clients call `client.perform {client_id, action (≤256 B), args?, origin?,
session_id?, block_id?, timeout_ms? (default 10000, max 30000)}` → `{result?, performed_by}`.
You get `client_perform_requested` (requests queue per client, max 16 waiting, answered one at a
time) → do it → `client.reply`.

`client.inspect {client_id}` → `{client (Client), actions?[{name, kind, title, category, args, source, description?, keywords?, repeats?}]}`.

**`client.reply`** (unordered; never waits behind your ordered requests) [llms §client.reply]:
`{call_id (req), result?, error? {code, message}}` → `{}`. Exactly one of result/error (`"result": null`
for no output). Prompt results: `{"text": "..."}`, `{"ids": ["..."]}`, `{"cancelled": true}`; can't
show → `error.code: "not_supported"`. Declined perform → `refused` / `not_supported` / `internal`.
Unknown or already-answered `call_id` → `not_found`. Messages > 4096 B are truncated.

Prompts go to every connected `kind: app` client offering rev ≥ 17, not already showing a prompt,
connection not lost. While a prompt is open, your later ordered requests run immediately (the asking
`client.action` stops holding the line). Close the prompt on `client_prompt_ended`, on `timeout_ms`,
or when your connection drops (you won't get `client_prompt_ended` for it) [bin: embedded rev notes].

Client-side action names Rex.app uses (for parity; the client implements them, the server never
runs them): `pane.split`, `pane.close`, `pane.zoom`, `client.tab.goto {index}`, `client.mode.enter
{name}`, `client.mode.exit`, `client.mode.exit_all`, plus `client.window.*`, `client.font.*` [llms
§client.keymap], [cli `rex do`], [bin]. Mac action reference: https://www.superlogical.com/rex/docs/reference/mac-actions (not read).

### 3.8 Keymap (`client.keymap`) [llms §client.keymap]

Request (all optional; empty request = config + scripts bindings, unchecked):
- `actions`: client actions you perform (enables unknown-action/arg checks; stored for inspect/perform).
- `server_actions`: `all` (default) \| `configured` \| `none`; what `actions` in the reply lists.
- `defaults`: your built-in layers (lowest first) `[{name (unique, no colon), bindings[{keys, action, args?, mode?}], removals[{keys, action?, mode?}]}]`.
- `overrides`: user-recorded shortcut layers (above config + scripts), same shape.
- Sending `client_id` or a top-level `bindings` → `bad_request`.

Stack bottom→top: `defaults` → config file (init.lua) → this client's `client.set_script` scripts → `overrides`.

Result:
- `bindings` (req): resolved list **in try order**; for a key, run the first binding whose action
  is available. Each `{keys: ["ctrl+b","c"], action, args?, source ("default" | "init.lua:12" | layer name), mode?}`.
- `diagnostics` (req): `[{severity: warning|error (unknown → warning), source?, message, action?, key? ("ctrl+a b"), mode?}]`; match to bindings by action/key/mode.
- `actions?`: server actions bindable: config-file actions (kind `lua`, with `source`), then each
  creator's block methods (no `title`, `args` = input schema: bind but don't list in menus) and block
  actions (have `title`, no `args`), sorted by creator then name.
- `modes?`: `[{name, exclusive (req), blocked? (array of key arrays)}]` sorted by name. **The client owns
  mode state** (`client.mode.enter/exit/exit_all`).
- `config` (req): `{path, exists, generation, instance_id, hash}`.

Key spelling: `cmd+d` (layout-following) vs `cmd+[KeyD]` (physical) are different keys; unreadable
spellings are preserved verbatim; sequences are arrays (`ctrl+b>c` in Lua becomes `["ctrl+b","c"]`).
A key can't both run a binding and start a sequence; higher one wins, with a warning. If the top
performable binding for a key is a sequence, the client waits for the next key.

Caching: reuse a stored result while your request is unchanged and `config.instance_id` and
`config.hash` match. Re-call after every `client.set_script`, every `keymap_changed` with a new hash,
and after reconnecting to a new `instance_id`.

`client.set_script {scripts[{name?, source}]}` → `{bindings? (single keys bound to Lua), all_keys? (never
sent by this server), diagnostics?}`; replaces all scripts; applies in every session this client
attaches; no `keymap_changed` is sent.

### 3.9 Undo close [llms §client.undo_close]

Send `undoable: true` on `block.close`, `session.close_window`, `session.destroy` when a *person*
closed something. `client.undo_close [O] {}` → `{session_id?, window_id?, block_id?}` reopens this
client's newest undoable close (server-wide history per client, ~1 min hold, no redo; `not_found`
when nothing left). Restored blocks keep IDs and come back owned by the caller; focus moves there
for every attached client. Their data streams were ended with `block_closed` → **open new streams**.
A revived session is announced by `session_created` (+ `session_moved`); nobody is attached and
blocks are unowned: attach like a new session. During the hold the block is closed for everyone
(not in view; calls → `not_found`), but `block_closed` arrives only when freed.

### 3.10 Hosts [llms §hosts.*]

```
Host
- id (string)                host:<uuid>, chosen by the adding device (server makes one if omitted)
- label (string, req)        unique ignoring case, ≤64 chars, no leading/trailing space
- endpoints (string[], req)  try in order; any form `rex -S` accepts. hosts.put refuses unix sockets / named pipes
- icon (string)              uninterpreted
- host_id (string)           server.status.host_id when added (detect "address now leads elsewhere")
- added_from (string)        display only
- updated_at (RFC 3339)      server-set
- source (string)            "init.lua:12" for rex.host declarations; server-set
+ unknown fields are stored and returned verbatim; round-trip them on put.
```

- `hosts.list {}` → `{hosts (req, sorted by label ci, then id), hash (req), diagnostics?}`.
- `hosts.put {host}` → `{host (stored), hash}`. Idempotent by id; same-label conflict → `conflict`;
  no state dir → `not_supported`; > 1 MiB store → `too_large`. Putting a declared host's id overrides
  the declaration; also restores a removed one.
- `hosts.remove {id}` → `{removed, hash}`; idempotent; removing a declared host hides it.
- Every change → `hosts_changed {hash}` to every client.
- Each device reads hosts from its **home** server (`rex home`), plus the local machine's own hosts
  (local wins on label clash) [cli `rex hosts`]. Live: home = local socket, `hosts: []` [live].

### 3.11 File upload / download (`rex.data.bytes.v1`)

Three APIs return a ticket directly (no `data.connect`); open `GET /api/data` with subprotocol
`rex.data.bytes.v1` and HELLO with that ticket. Refs: `upload:<uuid>` / `download:<uuid>`
(lower-case canonical UUID chosen by the client). A transfer is one stream and **cannot be resumed**.

| Method | Args | Result | Stream |
| --- | --- | --- | --- |
| `com.superlogical.terminal.upload_begin` (drop a file on a pane) | `ref` (req), `name` (req; last path component), `size` (req, exact), `batch?` (client-chosen id), `index?` (0-based), `count?` (req with batch) | `ticket`, `expires_in_ms` | client sends file bytes, then half-closes. When the batch's last file arrives the terminal **types every path** (as a paste) and only then ends each stream with `ok`. Any other code ⇒ nothing typed, nothing left. Errors before bytes: bad_request, too_large, conflict (too many reserved). |
| `com.superlogical.terminal.download_begin` | `ref` (req), `path` (req; relative to foreground process cwd, `~` ok), `if_none_match?` (version) | `ticket?`, `expires_in_ms?`, `not_modified?`, `path` (abs), `name`, `size`, `modified_at`, `version?` (cache key; absent ⇒ don't cache) | server sends file then half-closes and ends with `ok`; `internal` (read failed) or `aborted` (terminal closed) ⇒ incomplete |
| `com.superlogical.fs.upload_begin` (needs an fs block: `session.new_block {flavor:"com.superlogical.fs.fs", options:{working_dir?}}`, close it after) | `ref` (req), `path?` (cp rules; trailing `/` = must be dir; "" = working dir), `roots` (req ≥1), `entries` (req), `size` (req, content bytes) | `ticket`, `expires_in_ms`, `path` | client writes an uncompressed **PAX tar**, ends input; keep reading. `ok` = in place; `policy`, `resource_exhausted`, `internal`, `aborted` = failed (destination unchanged except partial renames) |
| `com.superlogical.fs.download_begin` | `ref` (req), `paths` (req; abs, `~`, or relative; Go `filepath.Match` globs, no `**`), `recursive?` | `ticket`, `expires_in_ms`, `roots`, `entries`, `size` | server sends tar, ends with `ok`; anything else or a tar without its two-zero-block end marker = incomplete |

Tar rules [bin: embedded rev notes]: PAX, relative forward-slash names, dirs before contents,
regular files/dirs/symlinks with perms+mtimes, no ownership, setuid/setgid/sticky dropped, devices
/FIFOs/sockets skipped. Treat received tars as hostile (reject absolute or `..` names, writes through
earlier symlinks, duplicates, hard links). fs blocks hold ≤ 16 waiting transfers; tickets expire.
`--no-fs` servers have no fs creator.

**Wire framing gap.** The published data-connection docs say bytes flow only server→client and
the server ignores client messages after WELCOME [llms §Data Connections]. That's true for the
terminal stream; `rex.data.bytes.v1` is **bidirectional** (client binary messages carry upload
bytes) and has a *half-close* plus a named *close code* (`ok`, `policy`, `resource_exhausted`,
`internal`, `aborted`; `block_closed` is "close code 2"). **How half-close and the code are encoded
on the WebSocket is not documented in any source available.** Rex.app has an error string "Rex sent
data after half-closing the stream." [bin]. Hypothesis to test: half-close = an empty binary
message or a dedicated frame; final code = WebSocket close reason text with status 1000 for `ok`.
Resolve by tracing `rex cp -v` against the local server (strace/`socat -v` on the unix socket)
before implementing uploads.

### 3.12 Clipboard (OSC 52) and selection

- Program copies (OSC 52) → `clipboard_written {text?, id?, bytes?}`. If `text` missing and
  `bytes` > 0, fetch with `com.superlogical.terminal.clipboard_read {id?, offset?, max_bytes?}` →
  `{id, data, total, eof}` (default 48 KiB/chunk, max 960 KiB; loop adding byte length of `data` to
  `offset` until `eof`; copies kept ~1 min). Rapid copies may be skipped; newest always sent. Only
  the client can touch the user's clipboard (server may be remote). Whether to honor OSC 52 writes is
  client policy (Ghostty-like "ask/allow/deny").
- Mouse selection finished → `selection_copied {text?, id?, bytes?}`; large text via
  `com.superlogical.terminal.blob_read {id?, offset?, max_bytes?}` → `{id, data, total, eof}` (kept ~5 min).
- Paste → `block.event {type:"paste", payload:{text}}`.
- No OSC 52 *read* path for programs appears in the API (none documented).

### 3.13 Ports and tunnels (port forwarding)

Discovering a terminal's listening ports: `com.superlogical.terminal.ports {}` → `{status (req): ok|partial|unsupported (unknown→partial), ports[{port, address, protocol ('tcp'), first_seen_at, pid?}], processes[Process], truncated?, id?}`;
then follow `ports_changed` (whole list each time, ≤1/s/terminal, background scan 1 s–5 min).
Call `ports` once on attach (no event is sent for pre-existing state). A missing port is really closed
only if the event/reply has `status: ok` and no `truncated`; a truncated reply has `id` → `blob_read`
from offset 0 to eof and decode as a ports reply.

Forwarding is done by **tunnel blocks** owned by the client (this is how `rex forward` works)
[cli `rex forward`], [bin: embedded rev notes]:

- `-L` (local port → server-side target): `session.new_block {flavor:"com.superlogical.tunnel.dial",
  options:{host, port, client_address:"127.0.0.1:8080"}}` (detached; caller becomes owner). The client
  listens locally; for each accepted TCP connection: `data.connect {session_id, block_id,
  data_ref_id: "conn:<name>" (name chosen by client), subprotocol: "rex.data.bytes.v1"}`, HELLO, then
  pipe bytes both ways. Block dials `host:port` per stream.
- `-R` (server port → client-side target): `session.new_block {flavor:"com.superlogical.tunnel.listen",
  options:{address?, port (0 = pick), client_target}}`; `com.superlogical.tunnel.info` returns the
  bound `address`. For each accepted connection the block emits `connection_requested {ref, peer,
  client}`; **only if `client` == your client_id**, `data.connect` that `ref` within 30 s and connect
  onward locally.
- Stream half-close = TCP half-close; stream ending with an error resets the TCP connection.
  Only the owner may open a tunnel's streams.
- `com.superlogical.tunnel.info {}` → `{flavor (req), target?, address?, client_address?, client_target?, last_owner?, connections (req)}`.
- Lifecycle: a forward is "active" while its owner is connected, "away" while lost, "orphaned" when
  nothing carries it (a listen tunnel then accepts connections that time out) → close orphans with
  `block.close` [cli `rex forward ls`]. Reconnecting client re-adopts its blocks by re-owning.
- `rex forward open BLOCK` = find the terminal's single listening port via `ports`, create a dial
  tunnel, open `http://127.0.0.1:<local>` in `$BROWSER` [cli].

### 3.14 Program status, progress, notifications

`com.superlogical.terminal.program_status {}` → `{records (req)[Record]}` sorted by id (root first,
parents before children). Programs report via OSC 7501.

```
Record
- id (string)            "build/test" (slash = parent/child); omitted for root
- state (string, req)    idle | working | done | blocked | error   (unknown -> idle)
- kind (string)          for blocked: permission | question | auth   (unknown -> omitted)
- progress (int|null)    0–100, working/blocked only
- app, effective_app (inherited from nearest parent with app), title, msg (plain text, don't interpret)
- updated_at (RFC 3339, req, server clock)
- owner ({pid, name}|null)   foreground process at report time
```

Follow with `program_status_changed` (full record replacement) and `program_status_removed`
(64 records max per terminal; eviction reason `evicted`). Also `progress_report` (OSC 9;4) and
`desktop_notification` (OSC 9/777), `bell`. These drive tab badges / "agent needs input" UI.

### 3.15 Screen text, search, lookup

There is **no server-side text search method**. Options:
- `com.superlogical.terminal.format {format?: text|html|vt, trim?, unwrap?, extra_* (vt only:
  charsets, cursor, hyperlink, keyboard, kitty_keyboard, modes, palette, protection, pwd,
  scrolling_region, style, tabstops), max_bytes?}` → `{content (req), id?, total?, eof?}`; without
  `max_bytes` the whole output must fit one message or `too_large`; with it, continue via `blob_read`.
  Scrollback ≈ 64 MiB per terminal [cli `rex capture`].
- A GUI should search its own Ghostty screen/scrollback (it has the full stream).
- Name lookup / command palette: `target.resolve {kinds (req: session|window|block|client; client
  alone), queries (req), context? {session_id, block_id, client_id}, scope? {session, window}}` →
  `{results[{query, status: resolved|not_found|ambiguous, target?, reason?, candidates?}]}`;
  `target.complete {kinds, prefix, context?, scope?}` → `{completions[{value, form: label|ordinal|id, target{kind, session_id?, window_id?, block_id?, client_id?, label, ordinal?, where?}}]}`.
  Match order: full ID → label (ci) → window position → ID suffix.

Other terminal getters: `title` → `{title, owner?{pid}}`; `pwd` → `{pwd?, owner?}`; `process` →
`{last_exit{exit_code, error?}|null, child?, foreground?, ancestors?, home?}`; `modes` →
`{screen: primary|alternate, modes[{name, number, ansi?, set, default?}]}` (doesn't wake idle
terminal); `input_mode` → `{echo, canonical, signals}` (password-prompt detection; not on Windows);
`list_dir {path?, prefix?, limit? (2000), files?}` → `{path, home, status: ok|missing|not_dir|denied, entries[{name, symlink?, file?}], truncated}` (path completion);
`clear`, `reset` → `{}`; `write {data}` → `{bytes_written}`.

### 3.16 Tailscale [llms §server.tailscale.*]

TailscaleStatus: `state` (req: disabled|starting|needs_login|needs_machine_approval|running; unknown →
starting), `error?`, `dns_name?`, `auth_url?` (while needs_login), `account? {login_name}`,
`tailnet_name?`, `allow_tailnet_members` (req), `tags?`, `https? {state: pending|available (unknown →
pending), url?}`, `control_url?`. Read via `server.status.tailscale`, follow via
`tailscale_status_changed` (attach_all/bootstrap only).

Mutations, **local socket only** (403 over TCP/Tailscale), each → `{tailscale}`:
`server.tailscale.enable {allow_tailnet_members (req), hostname?, auth_key?, advertise_tags?, control_url?}`
(already on ⇒ only applies allow_tailnet_members), `server.tailscale.disable {}` (keeps sign-in;
idempotent), `server.tailscale.login {}` (auth_url may arrive later by event), `server.tailscale.logout {}`,
`server.tailscale.rename {hostname}` (1–63 LDH). Server reachable over tailnet only when
`https.state == available`; `https.url` is the address to give other devices
(`rex server tailscale pair` shows it as a QR code [cli]). Runtime-only: a restart returns to start
flags (`--tailscale`).

### 3.17 Config reload

`server.config_reload {}` → `{generation (req), diagnostics (req)}`; local socket only. Failed load
keeps the last good bindings/actions/hosts. Every client then gets `keymap_changed {generation,
hash}` (and `hosts_changed` if hosts changed). Config file: `REX_CONFIG`, else
`$XDG_CONFIG_HOME/rex/init.lua` (`~/.config/rex/init.lua`) [cli `rex config`]. A remote GUI can't
trigger reload; tell the user to run `rex config reload` there.

### 3.18 macOS-only (ignore on Linux)

`server.apple.grant_file_access`, `server.apple.privacy_status` (local socket only).

---

## 4. Connecting to servers

### 4.1 Endpoint / address forms (`-S`, host `endpoints`) [cli Global Options], [remote], [bin]

| Form | Meaning |
| --- | --- |
| `/abs/path.sock` or `unix:///abs/path.sock` | Unix socket. Any HTTP Host works (`ws://localhost/api/control`). |
| `ssh://[USER@]HOST[:PORT][/SOCKET]` | via system ssh (§4.3). No socket ⇒ the SSH user's personal server (autostarted). IPv6 in brackets; no password, query, fragment; no `:` in socket path. |
| `https://[ACCOUNT@]host[:port]` | TLS WebSocket (Tailscale built-in/Serve). `ACCOUNT@` selects a login-server account. |
| `http://[ACCOUNT@]host:port` | plain WS (tailnet address listener, or `--allow-anonymous` LAN/VPN listener). |
| `host:port` | an address (a value with a port is always an address) |
| bare `host` | tries a host **label** first (from `rex hosts`), else `https://host:443` → `https://host:7297` → `http://host:7297` [remote §Adding the Server to a Client] |
| `npipe:////./pipe/<name>` or `\\.\pipe\<name>` | Windows named pipe (`\\.\pipe\rex-<SID>`) |

Local default endpoints (Linux):
- **Personal server**: `$XDG_RUNTIME_DIR/rex/server.sock` → live `/run/user/1000/rex/server.sock`
  (mode 0600, dir 0700) [live], [modes §Personal Server]. Without `/run/user` (containers, FreeBSD):
  `~/.local/state/rex/run/server.sock`. `REX_RUNTIME_DIR` overrides the directory. The personal
  server also listens on `login-server://$XDG_RUNTIME_DIR/rex/login-server.sock` (admission
  `login_server`), which is how a login server hands connections to it [live].
- **Shared server**: `/run/rex/server.sock` (group `rex`, 0660) [shared].
- **Login server**: `/run/rex/login-server.sock` (root only) [login].
- State/logs: `~/.local/state/rex` (`$XDG_STATE_HOME/rex`), per-machine subdir on shared homes
  (`machines/<machine-id key>`) [modes].

Remote listeners (server side, for UX copy): built-in Tailscale (`--tailscale`,
`https://rex.<tailnet>.ts.net`), Tailscale Serve (`--extra-listen tailnet-serve:///run/rex/serve.sock`
+ `tailscale serve`), tailnet address (`--extra-listen tailnet://:7297` → `http://host.<tailnet>.ts.net:7297`),
plain HTTP (`--extra-listen :7297 --allow-anonymous`, every connection has full access) [remote].
The welcome may advertise `carriers` (e.g. `quic` with `port` and `alpn`) as alternative transports
[llms §Opening the Connection].

### 4.2 Identity and auth

No tokens, passwords, or keys in the Rex protocol. **Trust comes from the transport** [remote], [login]:
Unix socket peer credentials (`peer`, uid/gid/pid), Windows pipe SID, Tailscale identity
(`tailscale`: user_id/login_name/node/tags via tsnet or the host's tailscaled), SSH (the server sees
the SSH login user as a local `peer`, because the bridge process connects to the Unix socket), or
nothing (`anonymous`, only with `--allow-anonymous`). Default admission: only the machine/node
owner; `--tailscale-allow-tailnet-members` / `--tailnet-allow-identified` widen it. A refused caller
gets HTTP 403 `{"error": "..."}` on every request [llms §Endpoints]. Data tickets are bound to the
same user as the control connection.

### 4.3 SSH transport mechanics

Docs: "Rex runs your own system `ssh` if available, so it uses your own keys, agents, config";
`rex` must be on the non-interactive PATH or in `~/.local/bin` [remote §SSH]. The exact mechanism
is undocumented; from the binaries [bin]:

1. **Hidden CLI** `rex __internal` (help: "Commands run by the files that rex skill setup installs"):
   - `rex __internal dial-stdio`; "Connect standard input and output to the Rex server on this
     machine". A raw byte bridge between stdio and the local server socket; honors global
     `--autostart` (default true), `-S`, `--timeout`.
   - `rex __internal autostart-status`; "Print the server status as JSON, starting the server first if autostart is on".
   - `rex __internal ssh-tunnel <endpoint> [--no-prompt]`; "Keep a connection open to a Rex server over ssh, for a Rex app".
   - `rex __internal askpass <prompt>`; relays ssh password/passphrase prompts to the Rex process
     that started ssh (via `SSH_ASKPASS_REQUIRE=force` + `REX_SSH_ASKPASS_SOCKET`).
2. **The `rex` CLI's ssh route** (`internal/server/lifecycle.sshRoute`, `internal/sshtunnel`):
   - Runs system `ssh` (error "no ssh on PATH or at %s") with options seen in the binary:
     `BatchMode=yes` (non-interactive), `ControlMaster=auto` + a private `ControlPath` (its own
     shared master, "ssh shared connection"), `ControlMaster=no`/`ControlPath=none` for helper
     runs, `ServerAliveInterval=15`, `ExitOnForwardFailure=yes`, `StreamLocalBindUnlink=yes`,
     `StreamLocalBindMask=0177`, `ClearAllForwardings=yes`.
   - **Discovery**: runs a POSIX `sh` script on the host that honors `REX_AUTOSTART` (`case
     "${REX_AUTOSTART-}" in ""|1|t|T|true|TRUE|True) …`), finds `rex` on PATH or at
     `$HOME/.local/bin/rex`, starts the personal server if needed and reports its socket. Fallbacks:
     "trying autostart-status" → `rex __internal autostart-status`; older rex → status only.
   - **Preferred transport**: an ssh **stream-local forward** (`-L <local private socket>:<remote
     server.sock>`), so every WebSocket (control + each data) is a normal connection to a local Unix
     socket.
   - **Fallback** (forward refused, host didn't report its socket, remembered refusal):
     "using dial-stdio" → `ssh … HOST rex __internal dial-stdio`, one ssh channel per connection.
3. **Rex.app** (`RexAPI/SSHWebSocket.swift`) speaks WebSocket over `ssh … rex __internal dial-stdio`,
   looking for rex on PATH, at `~/.local/bin/rex`, and at
   `~/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS/rex`;
   it also launches the `ssh-tunnel` helper ("Started SSH helper for … pid=") [bin].

**Recommended for Little Arms** (simplest, no dependency on the local rex CLI):
- One ssh process per WebSocket: `ssh -T -o BatchMode=yes [-p PORT] [-l USER] HOST 'rex __internal dial-stdio || ~/.local/bin/rex __internal dial-stdio'`
  (for `/SOCKET`, prepend `-S /SOCKET` to the rex args; unverified). Do the HTTP/1.1 WebSocket
  upgrade (`Host: localhost`, `Sec-WebSocket-Protocol: rex.control.v1` or the data subprotocol) on
  ssh's stdin/stdout. Use an app-owned `ControlMaster=auto`/`ControlPersist`/`ControlPath` so data
  connections don't re-authenticate.
- Alternative (closer to the CLI): run `ssh -N -L $XDG_RUNTIME_DIR/little-arms/<host>.sock:<remote
  socket>` after discovering the remote socket from `rex __internal autostart-status` (its
  `listeners[primary].addresses[0]`), then treat it as a local Unix endpoint.
- Detect "rex not installed" (exit 127) and offer `rex server install ssh://USER@HOST` [cli
  `rex server install`], which installs Rex there, sets up the systemd unit + linger, and adds the
  host to your hosts list.
- `REX_AUTOSTART=0` on the host disables autostart over SSH too.

### 4.4 Login server account selection [login §Choosing an Account], [cli `rex login-server`]

`https://ACCOUNT@host[:port]` or `http://ACCOUNT@host:port` (only in http(s) addresses). Without an
account: the caller's `defaults` entry in `/etc/rex/accounts.jsonc`, or the only allowed account.
Principals: `tailscale:alice@example.com`, `tailscale:tag:ci`, `tailscale:*`, `tailscale:tag:*`,
`peer:1000`, `identified`, `anonymous`; `"*"` account = any uid ≥ 1000. Local users use sudo to pick
another account. The login server proxies to that account's server (= their personal server on
systemd-logind machines), so the client then talks to an ordinary server; `principal.path` contains
`login-server`.

### 4.5 Local server autostart and lifetime [modes §Personal Server], [win §Server Lifetimes], [upgrade]

- Any `rex` command (and `dial-stdio`) autostarts a personal server if none runs at the default
  socket (only for sockets in `$XDG_RUNTIME_DIR/rex` / `REX_RUNTIME_DIR`). Disable with
  `REX_AUTOSTART=0` or `--autostart=false`. An autostarted server runs with **exit-empty**:
  `server.status.exit_empty: true`; it stops ~10 s after its last session **and** last connection.
- `rex server start` starts a persistent one (idempotent; options only apply to a new server).
- `rex server install` (Linux): enables the `rex.socket` systemd **user** unit (socket activation)
  and `loginctl enable-linger`; `--user` = only while logged in. Logs: `journalctl --user -u rex`.
- **Linger**: on Linux the personal server's socket (and server) go away at logout, killing all
  sessions, unless lingering is on (`loginctl enable-linger`) [remote §SSH].
- A GUI that connects to the local server should: connect to the socket; if absent, either run
  `rex server start` (persistent, recommended for a GUI) or rely on autostart via the CLI. If it
  connected to an `exit_empty` server, warn that sessions die once everything closes.
- Upgrades: the personal server keeps running the old version until it stops; Rex.app restarts an
  idle server itself (`server.stop {if_idle:true}`) [upgrade], [bin]. Version skew is negotiated by
  API revision; too-far apart → close 1008 "update the server/client".

### 4.6 Environment variables

Set **inside Rex terminals** [cli `rex` Command Targets], [llms §session.transfer_window], [bin]:

| Var | Meaning |
| --- | --- |
| `REX_SERVER` | address of the server running the terminal |
| `REX_BLOCK` | the terminal's own block ID (a full block ID also names its session in session queries) |
| `REX_SESSION` | session at program start (stale after `transfer_window`) |
| `TERM` | `xterm-rex` where the account has the terminfo + ssh guard, else `xterm-256color` (Windows always) |
| `TERM_PROGRAM=rex`, `TERM_PROGRAM_VERSION` | [bin] |
| `REX_BIN_DIR` | rex's bin dir, for shells that reset PATH (Nix) |

Read by the CLI / server:

| Var | Meaning |
| --- | --- |
| `REX_SERVER` | default `-S` |
| `REX_CLIENT` | default `-C` client |
| `REX_HOME` | home server override (beats `home.json`) |
| `REX_CONFIG` | config file path |
| `REX_RUNTIME_DIR` | socket directory (Windows: pipe-name suffix) |
| `REX_AUTOSTART` | `0` disables autostart (also over SSH) |
| `REX_TERM` | force a TERM name for new terminals (`xterm-256color` = off switch; `auto`) |
| internal | `REX_SSH_ASKPASS_SOCKET`, `REX_SERVER_READY_FD/PATH`, `REX_SERVER_START_*`, `REX_SERVER_LOG_PATH`, `REX_CGROUP_DELEGATED`, `REX_PACKAGE_HOST`, `REX_TEST_*` [bin] |

### 4.7 Terminfo [install §Package Contents, §The SSH Fallback], [cli `rex terminfo`]

Rex's terminal type is `xterm-rex`. Packages install it plus `/etc/ssh/ssh_config.d/50-rex.conf`
(sends `xterm-256color` to hosts that lack the entry; needs OpenSSH ≥ 8.7 to be effective, breaks
ssh < 7.8). Per account: `rex terminfo setup` (`~/.terminfo` + guard Include in `~/.ssh/config`),
`rex terminfo status`, `rex terminfo show | tic -x -`, `rex terminfo host install DEST`. The client
renders with Ghostty, so it needs no terminfo itself; the setting matters for UX hints.

---

## 5. CLI surface worth mirroring in a GUI [cli]

| Command | GUI equivalent |
| --- | --- |
| `rex new [LABEL] [-- CMD]` / `rex session new` | New session (cwd, shell, keep-open, window label) → `session.create` |
| `rex ls` / `session ls/inspect/rename/move/kill` | Session sidebar: list, rename, drag-reorder, kill (`session.destroy undoable`) |
| `rex run [-- CMD]` (new window) / `rex split [--split right|left|above|below] [--ratio]` | New tab / split pane with optional command |
| `rex window new/ls/focus/move [--to SESSION]/rename/close` | Tabs: new, switch, reorder, move tab to session, rename, close |
| `rex block ls/inspect/focus/rename/close/new/types/call/stream` | Pane menu, detached-pane list, "inspect block" dev view |
| `rex focus TARGET|left|right|up|down|next|prev [--wrap]` | Focus navigation keys |
| `rex zoom [--on|--off]`, `rex move BLOCK DIR ANCHOR`, `rex swap`, `rex resize` | Zoom, drag pane to edge, swap, border drag |
| `rex send TEXT`, `rex send-key KEY…`, `rex capture [--format text|html|vt]` | Paste/broadcast input, "copy screen as text/HTML" |
| `rex do ACTION [KEY=VALUE]` / `rex actions` | Command palette (client.keymap actions + client.action) |
| `rex keymap`, `rex config check/reload` | Keybinding viewer with diagnostics; "reload config" (local only) |
| `rex client ls/inspect` | Connected-clients panel (who owns which pane) |
| `rex events`, `rex wait` | (debug) event log viewer; "notify when command finishes" |
| `rex forward new -L/-R`, `forward open/share/ls/close` | Ports panel: forward a detected dev-server port, open in browser, list/close forwards |
| `rex cp [-r] SRC… DEST` | Drag-drop upload / download via fs or terminal upload/download |
| `rex hosts [list/add/edit/remove/check]`, `rex home [set/unset]` | Host manager (add `ssh://…`, `https://…`), reachability check, home server picker |
| `rex server status/start/stop/logs/install/uninstall` | Local server status/start; "keep running at boot" (install) |
| `rex server tailscale on/off/login/logout/rename/pair` | Remote-access settings, QR pairing |
| `rex whoami` | "Connected as …" in host menu |
| `rex terminfo …`, `rex skill …` | Setup assistant items |
| `rex version` | About box (client + `server.version`) |

Global options: `-S/--server`, `-C/--client`, `--autostart` (default true), `--timeout` (10 s),
`--color`, `-v`.

---

## 6. Gotchas for implementers

### 6.1 Ordering

- Ordered methods (one at a time per connection, in arrival order) [llms §Order of Requests]:
  `block.close`, `block.event`, `client.action`, `client.key`, `client.undo_close`,
  `focus_history.reverse`, `session.close_layer`, `session.close_window`, `session.detach_block`,
  `session.disown_block`, `session.float_block`, `session.focus_*` (block, direction, next/previous
  pane, next/previous window, window), `session.move_block`, `session.move_window`,
  `session.new_layer`, `session.new_split`, `session.new_window`, `session.own_block`,
  `session.set_layer_state`, `session.swap_blocks`, `session.transfer_window`, `session.zoom_block`.
- Everything else (all **block methods** incl. `terminal.write`, `resize`, `set_theme`; labels;
  `resize_pane`, `resize_layer`, raise/lower; `client.reply`) runs concurrently, and responses can
  come back out of order. Two `write`s need you to await the first.
- So: keys → `client.key`/`block.event`, keybound actions → `client.action`, never call the block
  method directly for a keybinding (it would overtake earlier keys).
- `client.key` without `block_id` resolves the focused block *at execution time in the ordered
  queue*, so "ctrl+b o" followed by typing lands where the focus change put it.
- `client.reply` never waits behind ordered requests (a waiting `client.action` holds the line).

### 6.2 Merging results with events

- Response `seq` = last event seq queued when the request started. Apply the result, drop events
  with `seq` ≤ response seq, apply later ones; events may arrive before the response; buffer them
  [llms §Combining Results With Events].
- Make event application idempotent; for views compare `revision`. `session_view_changed` can arrive
  out of revision order.
- `event_dropped` (event > message limit) keeps the seq gapless; refetch.

### 6.3 Reconnect and idempotency

- Control: 60 s grace; send `reconnect_token`; check `welcome.client.resumed`. Events during the gap
  are lost, `seq` restarts at 1: **refetch views** (re-bootstrap with `attach_session_ids`).
  In-flight requests may have executed: before retrying non-idempotent ones (`new_window`,
  `new_split`, `write`, `create`), check state.
- Safe to repeat: `session.attach`, `session.detach`, `hosts.put` (client-chosen id),
  `hosts.remove`, `server.tailscale.disable/login`, setting a label to its current value,
  `move_window`/`move` to current place, `detach_block` of a detached block, `own_block`.
  Not safe: everything that creates blocks/windows/sessions, `write`, `block.event`, `client.key`,
  toggling `zoom_block` without `zoom`, `close_window` twice (`not_found`).
- Resumed owner gets its blocks back (`reason: restore`) unless someone else took them.
- `instance_id` changed ⇒ server restarted: resend `client.set_script`, refetch keymap, re-own,
  reopen all data streams (sessions/layouts are restored but programs are not).
- Data streams: 60 s resume window, exact byte count (count only consumed bytes, not WELCOME),
  ticket single-use even on failure, tickets expire (60 s), REJECT 0x01 if another user presents it.
  `1013 data reconnect required` (also when backlog overflowed while you were away) ⇒ new ticket
  + HELLO; `4000 block closed` ⇒ don't reconnect.
- File transfers and tunnels (`rex.data.bytes.v1`) cannot be resumed.

### 6.4 Limits and sizes

- Control message ≤ `welcome.limits.max_message_bytes` (1 MiB here; ≥ 64 KiB guaranteed), measured
  after decompression. Oversized **result** → `too_large` (connection stays). Oversized **request**
  → close **1009**: check size client-side first; send large requests fragmented so pings flow.
  Oversized **event** → `event_dropped`.
- Hello < 512 bytes, never compressed (it carries the reconnect token); sent within 5 s.
- Event backlog > 8 MiB ⇒ close 1008 `event backlog exceeded` ⇒ reconnect + re-bootstrap. Keep the
  event reader independent of slow UI work; `event_scope:"all"` raises volume (block events of every
  session).
- Data messages 1–64 KiB; boundaries meaningless.
- Defaults: `--max-sessions 64`, `--max-blocks 1024` (server-wide), `--max-windows 64` per session,
  `--max-panes 64` per window → `conflict` [cli `rex server run`]. `client.perform` queue 16 per
  client, timeout ≤ 30 s. Block method chunk reads ≤ 960 KiB. Labels 128 chars; client label 64 B.
- Pings: server pings every 120 s, 60 s timeout, 3 misses → 1001. Ping the server on the same
  schedule (or more often over SSH) to notice dead links.

### 6.5 Attachment rules

- `data.connect`, `own_block`, `disown_block` need `session.attach`/`bootstrap`; `attach_all` is
  not enough (`conflict` / `bad_request`).
- Most `session_id` methods need *some* attachment (attach_all suffices). `client.list`,
  `client.perform`, `session.list`, `server.*` need none.
- `session.create` doesn't attach; `session.destroy` detaches everyone.
- One data connection per (client, block, data source): a second HELLO gets REJECT 0x02; use RESUME
  to replace a dropped one. Two windows of Little Arms showing the same pane must share one stream
  (or use two control connections = two clients).

### 6.6 Ownership and size semantics

- Size follows the owner; non-owners' `resize`/`set_theme` are stored as *desired* and applied when
  they become owner. Render at the stream's `resize` size, not your pane size.
- `resize` APC is sent after the snapshot and on size change, **not** on owner change alone; use
  `block_owner_changed` to update "who drives the size".
- The view's `owner` field changes also bump the view revision.

### 6.7 API revision negotiation

- Send `api_revision: 23` and an `api_min_revision` you can actually handle; the welcome's
  `api_revision` is what every later message uses; no overlap ⇒ close 1008. The server translates
  older revisions, so write against 23.
- Newer methods on older servers: `method_not_found` (older servers: `not_found`) or
  `revision_too_low`. Feature-detect block methods via `block_creator.list` / `describe_block`
  (e.g. `upload_begin`, `download_begin`, `ports`), and server features via `welcome.features`.
- Only send new message types / fields when the negotiated revision or `features` includes them.
- Unknown enum values: follow each field's stated default (layer kind → floating, direction →
  horizontal, placement → detached, connection_state → connected, program state → idle, ports status
  → partial, tailscale state → starting, https state → pending, outcome → failed, diagnostic severity
  → warning). Skip unknown events, message types, block event names, protocols in ports.

### 6.8 Misc

- `rex hosts` docs say hosts are "CLI-only… doesn't sync to your GUI client" today [remote], but the
  `hosts.*` API + `hosts_changed` are exactly what a GUI should use (home server list).
- Local-only methods (403 / `internal` over TCP or Tailscale, and over SSH-forwarded connections
  they are local): `server.stop`, `server.config_reload`, `server.tailscale.*`, `server.apple.*`.
  Over SSH the bridge connects to the Unix socket, so these work for SSH-connected clients.
- `session.resize_pane` always bumps revision even when unchanged: debounce border drags.
- Closing with WS status 1000 ends a data stream; any other close leaves it resumable for 60 s;   close cleanly when a pane goes away.
- `undoable` closes: follow the view for pane removal; `block_closed` may lag a minute.
- `transfer_window` and `undo_close` both end streams; reopen.
- Prompts/perform requests target **this connection's client**; reply on the same connection.

## 7. Open questions (verify before implementing)

1. Exact `mouse`/`wheel` payload required fields and value types (from binary only).
2. `rex.data.bytes.v1` half-close and close-code encoding on the WebSocket (uploads, tunnels).
3. Whether `rex -S /SOCKET __internal dial-stdio` is how `ssh://host/SOCKET` reaches a non-default
   socket, and what `rex __internal ssh-tunnel` prints/expects.
4. Whether `block.event` `key` payload is byte-for-byte the `client.key.key` object (assumed).
5. Mac client action catalog (https://www.superlogical.com/rex/docs/reference/mac-actions), not read
   here, for keymap parity.
