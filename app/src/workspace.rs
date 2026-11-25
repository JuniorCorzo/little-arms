//! The session model QML binds to. A tokio runtime on its own thread owns
//! the control connection and the data streams; QML talks to it through
//! commands, and it publishes state back as JSON properties on the Qt thread.

use std::collections::{HashMap, HashSet};
use std::path::PathBuf;
use std::pin::Pin;

use cxx_qt::{CxxQtThread, CxxQtType, Threading};
use cxx_qt_lib::QString;
use rex_client::{ClientInfo, Control, Event};
use serde_json::{json, Value};
use tokio::sync::mpsc;

use crate::terminal_ffi;

#[cxx_qt::bridge]
pub mod qobject {
    unsafe extern "C++" {
        include!("cxx-qt-lib/qstring.h");
        type QString = cxx_qt_lib::QString;
    }

    extern "RustQt" {
        #[qobject]
        #[qml_element]
        #[qml_singleton]
        #[qproperty(QString, status)]
        #[qproperty(QString, session_id, cxx_name = "sessionId")]
        #[qproperty(QString, host_label, cxx_name = "hostLabel")]
        #[qproperty(QString, sessions_json, cxx_name = "sessionsJson")]
        #[qproperty(QString, view_json, cxx_name = "viewJson")]
        #[qproperty(QString, blocks_json, cxx_name = "blocksJson")]
        type Workspace = super::WorkspaceRust;

        #[qinvokable]
        fn start(self: Pin<&mut Workspace>);
        #[qinvokable]
        #[cxx_name = "runAction"]
        fn run_action(self: Pin<&mut Workspace>, name: &QString, args_json: &QString);
        #[qinvokable]
        #[cxx_name = "focusBlock"]
        fn focus_block(self: Pin<&mut Workspace>, block_id: &QString);
        #[qinvokable]
        #[cxx_name = "focusWindow"]
        fn focus_window(self: Pin<&mut Workspace>, window_id: &QString);
        #[qinvokable]
        #[cxx_name = "switchSession"]
        fn switch_session(self: Pin<&mut Workspace>, session_id: &QString);
        #[qinvokable]
        #[cxx_name = "sendKey"]
        fn send_key(self: Pin<&mut Workspace>, block_id: &QString, key_json: &QString);
        #[qinvokable]
        #[cxx_name = "writeText"]
        fn write_text(self: Pin<&mut Workspace>, block_id: &QString, text: &QString);
        #[qinvokable]
        fn paste(self: Pin<&mut Workspace>, block_id: &QString, text: &QString);
        #[qinvokable]
        #[cxx_name = "blockEvent"]
        fn block_event(self: Pin<&mut Workspace>, block_id: &QString, kind: &QString, payload_json: &QString);
        #[qinvokable]
        #[cxx_name = "resizeBlock"]
        fn resize_block(self: Pin<&mut Workspace>, block_id: &QString, cols: i32, rows: i32, cell_w: i32, cell_h: i32);
        #[qinvokable]
        #[cxx_name = "setTerminalTheme"]
        fn set_terminal_theme(self: Pin<&mut Workspace>, theme_json: &QString);
    }

    impl cxx_qt::Threading for Workspace {}
}

#[derive(Default)]
pub struct WorkspaceRust {
    status: QString,
    session_id: QString,
    host_label: QString,
    sessions_json: QString,
    view_json: QString,
    blocks_json: QString,
    commands: Option<mpsc::UnboundedSender<Command>>,
}

enum Command {
    Action(String, Value),
    FocusBlock(String),
    FocusWindow(String),
    SwitchSession(String),
    Key(String, Value),
    Write(String, String),
    Paste(String, String),
    BlockEvent(String, String, Value),
    Resize(String, i32, i32, i32, i32),
    Theme(Value),
}

impl qobject::Workspace {
    pub fn start(mut self: Pin<&mut Self>) {
        if self.rust().commands.is_some() {
            return;
        }
        let (tx, rx) = mpsc::unbounded_channel();
        self.as_mut().rust_mut().commands = Some(tx);
        self.as_mut().set_status(QString::from("connecting"));
        let qt = self.qt_thread();
        std::thread::Builder::new()
            .name("rex".into())
            .spawn(move || {
                let runtime = tokio::runtime::Builder::new_multi_thread()
                    .worker_threads(2)
                    .enable_all()
                    .build()
                    .expect("tokio runtime");
                runtime.block_on(async move {
                    if let Err(e) = run(rx, qt.clone()).await {
                        let msg = QString::from(&format!("error: {e}"));
                        let _ = qt.queue(move |ws| ws.set_status(msg));
                    }
                });
            })
            .expect("spawn rex thread");
    }

    fn command(&self, cmd: Command) {
        if let Some(tx) = &self.rust().commands {
            let _ = tx.send(cmd);
        }
    }

    pub fn run_action(self: Pin<&mut Self>, name: &QString, args_json: &QString) {
        let args = serde_json::from_str(&args_json.to_string()).unwrap_or(Value::Null);
        self.command(Command::Action(name.to_string(), args));
    }
    pub fn focus_block(self: Pin<&mut Self>, block_id: &QString) {
        self.command(Command::FocusBlock(block_id.to_string()));
    }
    pub fn focus_window(self: Pin<&mut Self>, window_id: &QString) {
        self.command(Command::FocusWindow(window_id.to_string()));
    }
    pub fn switch_session(self: Pin<&mut Self>, session_id: &QString) {
        self.command(Command::SwitchSession(session_id.to_string()));
    }
    pub fn send_key(self: Pin<&mut Self>, block_id: &QString, key_json: &QString) {
        if let Ok(key) = serde_json::from_str(&key_json.to_string()) {
            self.command(Command::Key(block_id.to_string(), key));
        }
    }
    pub fn write_text(self: Pin<&mut Self>, block_id: &QString, text: &QString) {
        self.command(Command::Write(block_id.to_string(), text.to_string()));
    }
    pub fn paste(self: Pin<&mut Self>, block_id: &QString, text: &QString) {
        self.command(Command::Paste(block_id.to_string(), text.to_string()));
    }
    pub fn block_event(self: Pin<&mut Self>, block_id: &QString, kind: &QString, payload_json: &QString) {
        let payload = serde_json::from_str(&payload_json.to_string()).unwrap_or(Value::Null);
        self.command(Command::BlockEvent(block_id.to_string(), kind.to_string(), payload));
    }
    pub fn resize_block(self: Pin<&mut Self>, block_id: &QString, cols: i32, rows: i32, cell_w: i32, cell_h: i32) {
        self.command(Command::Resize(block_id.to_string(), cols, rows, cell_w, cell_h));
    }
    pub fn set_terminal_theme(self: Pin<&mut Self>, theme_json: &QString) {
        if let Ok(theme) = serde_json::from_str(&theme_json.to_string()) {
            self.command(Command::Theme(theme));
        }
    }
}

const SHELL: &str = "com.superlogical.terminal.shell";
const TERMINAL: &str = "com.superlogical.terminal";

/// Everything the worker knows about the session it's showing.
struct State {
    control: Control,
    socket: PathBuf,
    qt: CxxQtThread<qobject::Workspace>,
    session: String,
    view: Value,
    sessions: Vec<Value>,
    blocks: HashMap<String, Value>,
    streams: HashSet<String>,
    owned: HashSet<String>,
    sizes: HashMap<String, (i32, i32, i32, i32)>,
    theme: Option<Value>,
}

async fn run(mut commands: mpsc::UnboundedReceiver<Command>, qt: CxxQtThread<qobject::Workspace>) -> rex_client::Result<()> {
    let socket = rex_client::ensure_local_server().await?;
    let info = ClientInfo {
        kind: "app".into(),
        platform: "linux".into(),
        name: "Little Arms".into(),
        version: env!("CARGO_PKG_VERSION").into(),
        label: None,
    };
    let (control, _welcome, mut events) = Control::connect_unix(&socket, info).await?;

    let boot = control
        .call(
            "session.bootstrap",
            json!({
                "event_scope": "session",
                "data_tickets": [{"creator_name": TERMINAL, "data_ref_id": "terminal",
                                  "subprotocol": "rex.data.terminal.v1"}],
            }),
        )
        .await?;

    let host = std::fs::read_to_string("/etc/hostname").map(|h| h.trim().to_string()).unwrap_or_default();
    let host = QString::from(&host);
    let _ = qt.queue(move |ws| ws.set_host_label(host));

    let mut state = State {
        control: control.clone(),
        socket,
        qt,
        session: String::new(),
        view: Value::Null,
        sessions: boot["attach_all"]["sessions"].as_array().cloned().unwrap_or_default(),
        blocks: HashMap::new(),
        streams: HashSet::new(),
        owned: HashSet::new(),
        sizes: HashMap::new(),
        theme: None,
    };

    if let Some(selected) = boot.get("selected_session").filter(|s| !s.is_null()) {
        state.session = selected["session"]["session_id"].as_str().unwrap_or_default().to_string();
        state.view = selected["view"].clone();
        for ticket in boot["data_tickets"].as_array().into_iter().flatten() {
            if let (Some(block), Some(t)) = (ticket["block_id"].as_str(), ticket["ticket"].as_str()) {
                state.open_stream(block.to_string(), Some(t.to_string()));
            }
        }
    } else {
        // A fresh server: make a first session with one shell.
        let created = control
            .call(
                "session.create",
                json!({"label": "main", "initial_windows": [{"layout": {"block": {"flavor": SHELL}}}]}),
            )
            .await?;
        let id = created["session_id"].as_str().unwrap_or_default().to_string();
        state.attach(id).await?;
        state.refresh_sessions().await;
    }
    state.after_view_change().await;
    state.publish_sessions();
    state.publish_status("connected");

    loop {
        tokio::select! {
            cmd = commands.recv() => {
                let Some(cmd) = cmd else { break };
                if let Err(e) = state.handle_command(cmd).await {
                    eprintln!("little-arms: {e}");
                }
            }
            event = events.recv() => {
                let Some(event) = event else {
                    state.publish_status("disconnected");
                    break;
                };
                state.handle_event(event).await;
            }
        }
    }
    Ok(())
}

impl State {
    fn focused_block(&self) -> Option<String> {
        let active = self.view["active_window_id"].as_str()?;
        self.view["windows"]
            .as_array()?
            .iter()
            .find(|w| w["window_id"] == active)?["focused_block_id"]
            .as_str()
            .map(str::to_string)
    }

    fn visible_blocks(&self) -> Vec<String> {
        let mut out = Vec::new();
        for window in self.view["windows"].as_array().into_iter().flatten() {
            for layer in window["layers"].as_array().into_iter().flatten() {
                for block in layer["blocks"].as_array().into_iter().flatten() {
                    if block["creator_name"] == TERMINAL
                        && let Some(id) = block["block_id"].as_str() {
                            out.push(id.to_string());
                        }
                }
            }
        }
        out
    }

    async fn attach(&mut self, session: String) -> rex_client::Result<()> {
        let attached = self.control.call("session.attach", json!({"session_id": session})).await?;
        self.session = session;
        self.view = attached.get("view").cloned().unwrap_or(attached);
        Ok(())
    }

    async fn refresh_view(&mut self) {
        if let Ok(view) = self.control.call("session.view", json!({"session_id": self.session})).await {
            let newer = view["revision"].as_u64() >= self.view["revision"].as_u64();
            if newer || self.view["session_id"] != view["session_id"] {
                self.view = view;
            }
        }
        self.after_view_change().await;
    }

    async fn refresh_sessions(&mut self) {
        if let Ok(list) = self.control.call("session.list", json!({})).await {
            self.sessions = list["sessions"].as_array().cloned().unwrap_or_default();
            self.publish_sessions();
        }
    }

    /// Open streams for new blocks, look up titles, and publish.
    async fn after_view_change(&mut self) {
        for block in self.visible_blocks() {
            if !self.streams.contains(&block) {
                self.open_stream(block.clone(), None);
            }
            if !self.blocks.contains_key(&block) {
                let mut info = json!({"title": "", "program": ""});
                let args = json!({"session_id": self.session, "block_id": block, "args": {}});
                if let Ok(t) = self.control.call("com.superlogical.terminal.title", args.clone()).await {
                    info["title"] = t["title"].clone();
                }
                if let Ok(p) = self.control.call("com.superlogical.terminal.process", args).await {
                    info["program"] = p["foreground"]["name"].clone();
                    info["cwd"] = p["foreground"]["cwd"].clone();
                }
                self.blocks.insert(block, info);
            }
        }
        self.publish_view();
        self.publish_blocks();
    }

    fn open_stream(&mut self, block: String, ticket: Option<String>) {
        self.streams.insert(block.clone());
        let control = self.control.clone();
        let session = self.session.clone();
        let socket = self.socket.clone();
        tokio::spawn(async move {
            let ticket = match ticket {
                Some(t) => t,
                None => {
                    let reply = control
                        .call(
                            "data.connect",
                            json!({"session_id": session, "block_id": block, "data_ref_id": "terminal",
                                   "subprotocol": "rex.data.terminal.v1"}),
                        )
                        .await;
                    match reply {
                        Ok(r) => r["ticket"].as_str().unwrap_or_default().to_string(),
                        Err(e) => {
                            eprintln!("little-arms: data.connect {block}: {e}");
                            return;
                        }
                    }
                }
            };
            match rex_client::open_terminal_stream(&socket, &ticket).await {
                Ok(mut stream) => {
                    let debug = std::env::var_os("LITTLE_ARMS_DEBUG").is_some();
                    if debug {
                        eprintln!("little-arms: stream {block} open, nonce {}", stream.nonce);
                    }
                    terminal_ffi::begin(&block, stream.nonce);
                    while let Some(chunk) = stream.chunks.recv().await {
                        if debug {
                            eprintln!("little-arms: stream {block} +{} bytes", chunk.len());
                        }
                        terminal_ffi::feed(&block, &chunk);
                    }
                    terminal_ffi::ended(&block);
                }
                Err(e) => eprintln!("little-arms: stream {block}: {e}"),
            }
        });
    }

    async fn handle_event(&mut self, event: Event) {
        match event.kind.as_str() {
            "session_created" | "session_destroyed" | "session_moved" => self.refresh_sessions().await,
            "session_event" => {
                if event.payload["session_id"] != self.session.as_str() {
                    return;
                }
                let inner = &event.payload["event"];
                match inner["type"].as_str().unwrap_or_default() {
                    "session_view_changed" => {
                        let revision = inner["payload"]["revision"].as_u64().unwrap_or(0);
                        if revision > self.view["revision"].as_u64().unwrap_or(0) {
                            self.refresh_view().await;
                        }
                    }
                    "session_label_changed" => self.refresh_sessions().await,
                    "block_event" => self.handle_block_event(&inner["payload"]),
                    _ => {}
                }
            }
            _ => {}
        }
    }

    fn handle_block_event(&mut self, payload: &Value) {
        let Some(block) = payload["block_id"].as_str() else { return };
        let name = payload["name"].as_str().unwrap_or_default();
        let name = name.rsplit('.').next().unwrap_or(name);
        let data = &payload["payload"];
        let entry = self.blocks.entry(block.to_string()).or_insert_with(|| json!({"title": "", "program": ""}));
        match name {
            "title_changed" => entry["title"] = data["title"].clone(),
            "process_changed" => {
                entry["program"] = data["foreground"]["name"].clone();
                entry["cwd"] = data["foreground"]["cwd"].clone();
            }
            "pwd_changed" => entry["pwd"] = data["pwd"].clone(),
            "bell" => entry["bell"] = json!(true),
            _ => return,
        }
        self.publish_blocks();
    }

    async fn handle_command(&mut self, cmd: Command) -> rex_client::Result<()> {
        let s = self.session.clone();
        match cmd {
            Command::Action(name, args) => self.action(&name, args).await?,
            Command::FocusBlock(block) => {
                self.control.send("session.focus_block", json!({"session_id": s, "block_id": block}));
            }
            Command::FocusWindow(window) => {
                self.control.send("session.focus_window", json!({"session_id": s, "window_id": window}));
            }
            Command::SwitchSession(id) => {
                if id != self.session {
                    self.control.send("session.detach", json!({"session_id": s}));
                    self.attach(id).await?;
                    self.after_view_change().await;
                    self.publish_sessions();
                }
            }
            Command::Key(block, key) => {
                self.control.send("client.key", json!({"session_id": s, "block_id": block, "key": key}));
            }
            Command::Write(block, text) => {
                // Committed input-method text goes down the same ordered path as
                // keys, so it can't overtake (or be overtaken by) typing.
                let key = json!({"key": "unidentified", "mods": "", "consumed_mods": "", "text": text,
                                 "unshifted_codepoint": 0, "composing": false, "action": "press"});
                self.control.send("client.key", json!({"session_id": s, "block_id": block, "key": key}));
            }
            Command::Paste(block, text) => {
                self.control.send(
                    "block.event",
                    json!({"session_id": s, "block_id": block, "event": {"type": "paste", "payload": {"text": text}}}),
                );
            }
            Command::BlockEvent(block, kind, payload) => {
                self.control.send(
                    "block.event",
                    json!({"session_id": s, "block_id": block, "event": {"type": kind, "payload": payload}}),
                );
            }
            Command::Resize(block, cols, rows, cw, ch) => {
                if self.sizes.get(&block) == Some(&(cols, rows, cw, ch)) {
                    return Ok(());
                }
                self.sizes.insert(block.clone(), (cols, rows, cw, ch));
                self.own(&block).await;
                self.control.send(
                    "com.superlogical.terminal.resize",
                    json!({"session_id": s, "block_id": block,
                           "args": {"columns": cols, "rows": rows, "cell_width_px": cw, "cell_height_px": ch}}),
                );
            }
            Command::Theme(theme) => {
                self.theme = Some(theme.clone());
                for block in self.owned.clone() {
                    self.control.send(
                        "com.superlogical.terminal.set_theme",
                        json!({"session_id": s, "block_id": block, "args": theme}),
                    );
                }
            }
        }
        Ok(())
    }

    /// Claim a block so it takes its size and colors from us.
    async fn own(&mut self, block: &str) {
        if self.owned.contains(block) {
            return;
        }
        let claimed = self
            .control
            .call("session.own_block", json!({"session_id": self.session, "block_ids": [block], "mode": "take"}))
            .await;
        if claimed.is_ok() {
            self.owned.insert(block.to_string());
            if let Some(theme) = &self.theme {
                self.control.send(
                    "com.superlogical.terminal.set_theme",
                    json!({"session_id": self.session, "block_id": block, "args": theme}),
                );
            }
        }
    }

    async fn action(&mut self, name: &str, args: Value) -> rex_client::Result<()> {
        let s = self.session.clone();
        // Pane buttons name their own pane; keys and the palette act on the focused one.
        let focused = args["block_id"].as_str().map(str::to_string).or_else(|| self.focused_block());
        let new_block = json!({"block": {"flavor": SHELL}});
        let split = |direction: &str, side: &str| {
            json!({"session_id": s, "anchor_id": focused, "direction": direction, "side": side,
                   "layout": new_block, "focus": true})
        };
        let c = &self.control;
        match name {
            "client.tab.new" => c.send("session.new_window", json!({"session_id": s, "layout": new_block, "focus": true})),
            "pane.split.right" => c.send("session.new_split", split("horizontal", "after")),
            "pane.split.left" => c.send("session.new_split", split("horizontal", "before")),
            "pane.split.down" => c.send("session.new_split", split("vertical", "after")),
            "pane.split.up" => c.send("session.new_split", split("vertical", "before")),
            "pane.close" | "client.close" => {
                if let Some(block) = focused {
                    c.send("block.close", json!({"session_id": s, "block_id": block, "undoable": true}));
                }
            }
            "pane.zoom" => c.send("session.zoom_block", json!({"session_id": s, "block_id": focused})),
            "pane.float" => c.send(
                "session.float_block",
                json!({"session_id": s, "block_id": focused, "bounds": [0.2, 0.15, 0.6, 0.6]}),
            ),
            "pane.focus.left" | "pane.focus.right" | "pane.focus.up" | "pane.focus.down" => {
                let dir = name.rsplit('.').next().unwrap_or("right");
                c.send("session.focus_direction", json!({"session_id": s, "direction": dir, "wrap": false}));
            }
            "pane.focus_next" => c.send("session.focus_next_pane", json!({"session_id": s, "wrap": true})),
            "pane.focus_previous" => c.send("session.focus_previous_pane", json!({"session_id": s, "wrap": true})),
            "client.tab.next" => c.send("session.focus_next_window", json!({"session_id": s, "wrap": true})),
            "client.tab.previous" => c.send("session.focus_previous_window", json!({"session_id": s, "wrap": true})),
            "client.tab.goto" => {
                let index = args["index"].as_u64().unwrap_or(1).saturating_sub(1) as usize;
                if let Some(w) = self.view["windows"].get(index) {
                    c.send("session.focus_window", json!({"session_id": s, "window_id": w["window_id"]}));
                }
            }
            "client.tab.close" => {
                if let Some(w) = self.view["active_window_id"].as_str() {
                    c.send("session.close_window", json!({"session_id": s, "window_id": w}));
                }
            }
            "client.undo_close" | "session.undo_close" => c.send("client.undo_close", json!({})),
            "session.new" => {
                let created = c
                    .call("session.create", json!({"initial_windows": [{"layout": new_block}]}))
                    .await?;
                if let Some(id) = created["session_id"].as_str() {
                    let old = self.session.clone();
                    self.control.send("session.detach", json!({"session_id": old}));
                    self.attach(id.to_string()).await?;
                    self.refresh_sessions().await;
                    self.after_view_change().await;
                }
            }
            "session.next" | "session.previous" => {
                let ids: Vec<String> =
                    self.sessions.iter().filter_map(|x| x["session_id"].as_str().map(str::to_string)).collect();
                if let Some(pos) = ids.iter().position(|id| *id == self.session) {
                    let n = ids.len();
                    let next = if name == "session.next" { (pos + 1) % n } else { (pos + n - 1) % n };
                    if next != pos {
                        let id = ids[next].clone();
                        self.control.send("session.detach", json!({"session_id": s}));
                        self.attach(id).await?;
                        self.after_view_change().await;
                        self.publish_sessions();
                    }
                }
            }
            "session.rename" => {
                if let Some(label) = args["label"].as_str() {
                    c.send("session.set_label", json!({"session_id": s, "label": label}));
                }
            }
            "client.tab.rename" => {
                if let (Some(w), Some(label)) = (self.view["active_window_id"].as_str(), args["label"].as_str()) {
                    c.send("session.set_window_label", json!({"session_id": s, "window_id": w, "label": label}));
                }
            }
            _ => {
                // Anything else may be a config action from init.lua.
                c.send(
                    "client.action",
                    json!({"action": name, "args": args, "origin": "palette", "session_id": s, "block_id": focused}),
                );
            }
        }
        Ok(())
    }

    fn publish_status(&self, status: &str) {
        let status = QString::from(status);
        let _ = self.qt.queue(move |ws| ws.set_status(status));
    }

    fn publish_view(&self) {
        let view = QString::from(&self.view.to_string());
        let session = QString::from(&self.session);
        let _ = self.qt.queue(move |mut ws| {
            ws.as_mut().set_session_id(session);
            ws.set_view_json(view);
        });
    }

    fn publish_blocks(&self) {
        let blocks = QString::from(&json!(self.blocks).to_string());
        let _ = self.qt.queue(move |ws| ws.set_blocks_json(blocks));
    }

    fn publish_sessions(&self) {
        let sessions = QString::from(&json!(self.sessions).to_string());
        let session = QString::from(&self.session);
        let _ = self.qt.queue(move |mut ws| {
            ws.as_mut().set_session_id(session);
            ws.set_sessions_json(sessions);
        });
    }
}
