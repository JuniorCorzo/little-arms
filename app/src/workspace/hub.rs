//! The connections behind the workspace: the local server plus each remote
//! host in the local server's host list. Every host gets a supervisor task
//! that connects, bootstraps and forwards events, and reconnects with backoff
//! when the connection drops, such as when the server restarts. The hub keeps
//! each host's last state on screen while it's away and merges every host's
//! sessions for QML.

use std::collections::{HashMap, HashSet};
use std::sync::Arc;
use std::time::Duration;

use cxx_qt::CxxQtThread;
use cxx_qt_lib::QString;
use rex_client::{ClientInfo, Control, Endpoint, Event};
use serde_json::{json, Value};
use tokio::sync::{mpsc, Notify};
use tokio::task::AbortHandle;

use super::{order_from, qobject, Command, Dirty, State, SHELL};

pub(super) const LOCAL: &str = "local";

fn client_info() -> ClientInfo {
    ClientInfo {
        kind: "app".into(),
        platform: "linux".into(),
        name: "Little Arms".into(),
        version: env!("CARGO_PKG_VERSION").into(),
        label: None,
    }
}

/// What a supervisor tells the hub. `generation` drops messages from a
/// supervisor the hub has since replaced.
enum HostMsg {
    Ready { key: String, generation: u64, control: Control, endpoint: Endpoint, boot: Value, status: Value },
    Event { key: String, generation: u64, event: Event },
    Lost { key: String, generation: u64, error: String },
    Failed { key: String, generation: u64, error: String },
}

/// A host's connection, whether or not it's up right now.
struct Slot {
    key: String,
    /// The hosts.list entry, for remote hosts; round-tripped on edits.
    record: Value,
    label: String,
    endpoints: Vec<String>,
    /// connecting, online, reconnecting, offline, this_computer (a saved
    /// host that turned out to be the local server), or duplicate (the same
    /// server as another host; `error` names it).
    phase: &'static str,
    error: String,
    status: Value,
    state: Option<State>,
    generation: u64,
    wake: Arc<Notify>,
    task: Option<AbortHandle>,
}

impl Slot {
    fn local(&self) -> bool {
        self.key == LOCAL
    }
    fn listed(&self) -> bool {
        self.state.is_some() && self.phase != "this_computer" && self.phase != "duplicate"
    }
}

impl Drop for Slot {
    fn drop(&mut self) {
        if let Some(task) = self.task.take() {
            task.abort();
        }
    }
}

struct Hub {
    qt: CxxQtThread<qobject::Workspace>,
    tx: mpsc::UnboundedSender<HostMsg>,
    /// The local server first, then remote hosts sorted by label.
    slots: Vec<Slot>,
    /// The host whose session is shown.
    active: String,
    preferred: String,
    theme: Option<Value>,
    next_generation: u64,
    published_status: String,
    /// Set once the user picks a session, so a slow host can't steal the view.
    user_switched: bool,
}

pub(super) async fn run(
    mut commands: mpsc::UnboundedReceiver<Command>,
    qt: CxxQtThread<qobject::Workspace>,
    preferred: String,
) {
    let (tx, mut rx) = mpsc::unbounded_channel();
    let host = std::fs::read_to_string("/etc/hostname").map(|h| h.trim().to_string()).unwrap_or_default();
    let mut hub = Hub {
        qt,
        tx,
        slots: Vec::new(),
        active: LOCAL.into(),
        preferred,
        theme: None,
        next_generation: 1,
        published_status: String::new(),
        user_switched: false,
    };
    hub.add_slot(LOCAL.into(), Value::Null, host, Vec::new());
    hub.publish_all();

    loop {
        tokio::select! {
            cmd = commands.recv() => {
                let Some(cmd) = cmd else { break };
                if let Err(e) = hub.command(cmd).await {
                    eprintln!("little-arms: {e}");
                }
            }
            msg = rx.recv() => {
                let Some(msg) = msg else { break };
                hub.host_msg(msg).await;
            }
        }
        hub.publish_dirty();
    }
}

/// Connect to the first endpoint that answers and attach to every session.
async fn connect(local: bool, endpoints: &[String]) -> rex_client::Result<(Control, Endpoint, mpsc::UnboundedReceiver<Event>, Value, Value)> {
    let candidates: Vec<Endpoint> = if local {
        vec![Endpoint::Unix(rex_client::ensure_local_server().await?)]
    } else {
        let mut all = Vec::new();
        for e in endpoints {
            match Endpoint::parse(e) {
                Ok(mut eps) => all.append(&mut eps),
                Err(err) => eprintln!("little-arms: {e}: {err}"),
            }
        }
        all
    };
    let mut last = rex_client::Error::Protocol("no addresses".into());
    for endpoint in candidates {
        let attempt = async {
            let (control, _welcome, events) = Control::connect(&endpoint, client_info()).await?;
            let listed = control.call("session.list", json!({})).await?;
            let ids: Vec<Value> = listed["sessions"]
                .as_array()
                .into_iter()
                .flatten()
                .map(|s| s["session_id"].clone())
                .collect();
            let boot = control
                .call("session.bootstrap", json!({"event_scope": "session", "attach_session_ids": ids}))
                .await?;
            let status = match boot.get("server_status").filter(|v| v.is_object()) {
                Some(s) => s.clone(),
                None => control.call("server.status", json!({})).await.unwrap_or(Value::Null),
            };
            Ok::<_, rex_client::Error>((control, events, boot, status))
        };
        let timeout = if local { Duration::from_secs(10) } else { Duration::from_secs(20) };
        match tokio::time::timeout(timeout, attempt).await {
            Ok(Ok((control, events, boot, status))) => return Ok((control, endpoint, events, boot, status)),
            Ok(Err(e)) => last = e,
            Err(_) => last = rex_client::Error::Protocol(format!("timed out reaching {}", endpoint.display())),
        }
    }
    Err(last)
}

fn supervise(
    tx: mpsc::UnboundedSender<HostMsg>,
    key: String,
    generation: u64,
    endpoints: Vec<String>,
    wake: Arc<Notify>,
) -> AbortHandle {
    let local = key == LOCAL;
    tokio::spawn(async move {
        let mut delay = Duration::from_millis(400);
        loop {
            match connect(local, &endpoints).await {
                Ok((control, endpoint, mut events, boot, status)) => {
                    delay = Duration::from_millis(400);
                    let ready = HostMsg::Ready { key: key.clone(), generation, control, endpoint, boot, status };
                    if tx.send(ready).is_err() {
                        return;
                    }
                    while let Some(event) = events.recv().await {
                        if tx.send(HostMsg::Event { key: key.clone(), generation, event }).is_err() {
                            return;
                        }
                    }
                    let lost = HostMsg::Lost { key: key.clone(), generation, error: "connection closed".into() };
                    if tx.send(lost).is_err() {
                        return;
                    }
                }
                Err(e) => {
                    let failed = HostMsg::Failed { key: key.clone(), generation, error: e.to_string() };
                    if tx.send(failed).is_err() {
                        return;
                    }
                }
            }
            tokio::select! {
                _ = tokio::time::sleep(delay) => {}
                _ = wake.notified() => {}
            }
            delay = (delay * 2).min(Duration::from_secs(10));
        }
    })
    .abort_handle()
}

impl State {
    fn new(control: Control, endpoint: Endpoint, local: bool) -> State {
        State {
            control,
            endpoint,
            local,
            dirty: Dirty::default(),
            current: String::new(),
            order: Vec::new(),
            views: HashMap::new(),
            blocks: HashMap::new(),
            streams: HashSet::new(),
            owned: HashSet::new(),
            sizes: HashMap::new(),
            theme: None,
        }
    }

    /// Take a fresh connection's bootstrap. Streams and ownership belong to
    /// the old connection, so they start over; sizes are kept and re-sent.
    fn rebind(&mut self, control: Control, endpoint: Endpoint, boot: &Value) {
        self.control = control;
        self.endpoint = endpoint;
        self.streams.clear();
        self.owned.clear();
        // Titles and programs may have changed while we were away (a server
        // restart resumes programs), so look them up again.
        self.blocks.clear();
        self.views.clear();
        for attached in boot["attached_sessions"].as_array().into_iter().flatten() {
            if let Some(id) = attached["session"]["session_id"].as_str() {
                self.views.insert(id.to_string(), attached["view"].clone());
            }
        }
        self.order = order_from(&boot["attach_all"]["sessions"]);
        self.dirty = Dirty { view: true, blocks: true, sessions: true };
    }

    /// Claim the shown terminals again and send their sizes, after a reconnect.
    async fn resync_sizes(&mut self) {
        let blocks = Self::terminal_blocks(self.view());
        let current = self.current.clone();
        for block in blocks {
            if let Some(&(cols, rows, cw, ch)) = self.sizes.get(&block) {
                self.own(&block).await;
                self.control.send(
                    "com.superlogical.terminal.resize",
                    json!({"session_id": current, "block_id": block,
                           "args": {"columns": cols, "rows": rows, "cell_width_px": cw, "cell_height_px": ch}}),
                );
            }
        }
    }
}

impl Hub {
    fn add_slot(&mut self, key: String, record: Value, label: String, endpoints: Vec<String>) {
        let generation = self.next_generation;
        self.next_generation += 1;
        let wake = Arc::new(Notify::new());
        let task = supervise(self.tx.clone(), key.clone(), generation, endpoints.clone(), wake.clone());
        self.slots.push(Slot {
            key,
            record,
            label,
            endpoints,
            phase: "connecting",
            error: String::new(),
            status: Value::Null,
            state: None,
            generation,
            wake,
            task: Some(task),
        });
        // Local first, then remote hosts by label.
        self.slots.sort_by_key(|s| (!s.local(), s.label.to_lowercase()));
    }

    fn slot(&self, key: &str) -> Option<&Slot> {
        self.slots.iter().find(|s| s.key == key)
    }
    fn slot_mut(&mut self, key: &str) -> Option<&mut Slot> {
        self.slots.iter_mut().find(|s| s.key == key)
    }
    fn state_mut(&mut self, key: &str) -> Option<&mut State> {
        self.slot_mut(key).and_then(|s| s.state.as_mut())
    }
    fn active_state(&mut self) -> Option<&mut State> {
        let key = self.active.clone();
        self.state_mut(&key)
    }

    /// The host that holds a session.
    fn host_of_session(&self, session: &str) -> Option<String> {
        self.slots
            .iter()
            .find(|s| s.listed() && s.state.as_ref().is_some_and(|st| st.views.contains_key(session)))
            .map(|s| s.key.clone())
    }

    /// Every listed session as (host, session), in sidebar order.
    fn all_sessions(&self) -> Vec<(String, String)> {
        let mut out = Vec::new();
        for slot in self.slots.iter().filter(|s| s.listed()) {
            if let Some(st) = &slot.state {
                for (id, _) in &st.order {
                    out.push((slot.key.clone(), id.clone()));
                }
            }
        }
        out
    }

    async fn show(&mut self, host: &str, session: &str) -> rex_client::Result<()> {
        if host != self.active {
            let old = self.active.clone();
            if let Some(st) = self.state_mut(&old) {
                st.current.clear();
                st.dirty.view = true;
            }
            self.active = host.to_string();
        }
        if let Some(st) = self.state_mut(host) {
            if st.current != session {
                st.switch_to(session).await?;
            } else {
                st.show_current().await;
            }
        }
        Ok(())
    }

    /// Show some session when the shown one went away: another on the same
    /// host, else the local server's first, else any host's.
    async fn ensure_shown(&mut self) {
        let active = self.active.clone();
        let current_ok = self
            .slot(&active)
            .and_then(|s| s.state.as_ref())
            .is_some_and(|st| !st.current.is_empty() && st.views.contains_key(&st.current));
        if current_ok {
            return;
        }
        let preferred = self.preferred.clone();
        let pick = self
            .host_of_session(&preferred)
            .map(|h| (h, preferred.clone()))
            .or_else(|| {
                let all = self.all_sessions();
                all.iter().find(|(h, _)| *h == active).or_else(|| all.first()).cloned()
            });
        if let Some((host, session)) = pick {
            let _ = self.show(&host, &session).await;
        }
    }

    async fn command(&mut self, cmd: Command) -> rex_client::Result<()> {
        match cmd {
            Command::Request(id, method, params) => {
                let host = params["session_id"]
                    .as_str()
                    .and_then(|s| self.host_of_session(s))
                    .unwrap_or_else(|| self.active.clone());
                self.request(id, &host, method, params);
            }
            Command::RequestHost(id, host, method, params) => self.request(id, &host, method, params),
            Command::Call(method, params) => {
                let host = params["session_id"]
                    .as_str()
                    .and_then(|s| self.host_of_session(s))
                    .unwrap_or_else(|| self.active.clone());
                if let Some(st) = self.state_mut(&host) {
                    st.control.send(&method, params);
                }
            }
            Command::CallHost(host, method, params) => {
                if let Some(st) = self.state_mut(&host) {
                    st.control.send(&method, params);
                }
            }
            Command::ProbeHost(id, address) => self.probe(id, address),
            Command::RetryHost(host) => {
                if let Some(slot) = self.slot(&host) {
                    slot.wake.notify_one();
                }
            }
            Command::SwitchSession(id) => {
                self.user_switched = true;
                if let Some(host) = self.host_of_session(&id) {
                    self.show(&host, &id).await?;
                }
            }
            Command::FocusWindow(session, window) => {
                self.user_switched = true;
                let host = if session.is_empty() { Some(self.active.clone()) } else { self.host_of_session(&session) };
                if let Some(host) = host {
                    if !session.is_empty() {
                        self.show(&host, &session).await?;
                    }
                    if let Some(st) = self.state_mut(&host) {
                        st.handle_command(Command::FocusWindow(String::new(), window)).await?;
                    }
                }
            }
            Command::Theme(theme) => {
                self.theme = Some(theme.clone());
                for slot in &mut self.slots {
                    if let Some(st) = slot.state.as_mut() {
                        st.handle_command(Command::Theme(theme.clone())).await?;
                    }
                }
            }
            Command::Action(name, args) => self.action(&name, args).await?,
            other => {
                if let Some(st) = self.active_state() {
                    st.handle_command(other).await?;
                }
            }
        }
        Ok(())
    }

    async fn action(&mut self, name: &str, args: Value) -> rex_client::Result<()> {
        match name {
            // These move across hosts, so the hub runs them.
            "session.next" | "session.previous" => {
                self.user_switched = true;
                let all = self.all_sessions();
                let active = self.active.clone();
                let current = self.slot(&active).and_then(|s| s.state.as_ref()).map(|st| st.current.clone());
                if let Some(pos) = all.iter().position(|(h, s)| *h == active && Some(s) == current.as_ref()) {
                    let n = all.len();
                    let next = if name == "session.next" { (pos + 1) % n } else { (pos + n - 1) % n };
                    if next != pos {
                        let (host, session) = all[next].clone();
                        self.show(&host, &session).await?;
                    }
                }
                Ok(())
            }
            "session.new" if args["host"].is_string() => {
                // A new session on a chosen host.
                let host = args["host"].as_str().unwrap_or(LOCAL).to_string();
                let label = args["label"].as_str().map(str::to_string);
                if self.state_mut(&host).is_none() {
                    return Ok(());
                }
                if host != self.active {
                    let old = self.active.clone();
                    if let Some(st) = self.state_mut(&old) {
                        st.current.clear();
                        st.dirty.view = true;
                    }
                    self.active = host.clone();
                }
                if let Some(st) = self.state_mut(&host) {
                    st.new_session(label.as_deref()).await?;
                }
                Ok(())
            }
            _ => {
                let host = args["session_id"]
                    .as_str()
                    .and_then(|s| self.host_of_session(s))
                    .unwrap_or_else(|| self.active.clone());
                let shown_before = self.state_mut(&host).map(|st| st.current.clone());
                if let Some(st) = self.state_mut(&host) {
                    st.action(name, args).await?;
                }
                // An action can switch sessions within a host (session.new);
                // make that host the shown one.
                let shown_after = self.state_mut(&host).map(|st| st.current.clone());
                if host != self.active && shown_after != shown_before && shown_after.as_deref().is_some_and(|s| !s.is_empty()) {
                    let session = shown_after.unwrap_or_default();
                    self.show(&host, &session).await?;
                }
                Ok(())
            }
        }
    }

    fn request(&self, id: String, host: &str, method: String, params: Value) {
        let qt = self.qt.clone();
        let control = self.slot(host).and_then(|s| s.state.as_ref()).map(|st| st.control.clone());
        tokio::spawn(async move {
            let (ok, result) = match control {
                Some(control) => match control.call(&method, params).await {
                    Ok(v) => (true, v.to_string()),
                    Err(e) => (false, json!({"error": e.to_string()}).to_string()),
                },
                None => (false, json!({"error": "not connected"}).to_string()),
            };
            let id = QString::from(&id);
            let result = QString::from(&result);
            let _ = qt.queue(move |ws| ws.reply(id, ok, result));
        });
    }

    fn probe(&self, id: String, address: String) {
        let qt = self.qt.clone();
        tokio::spawn(async move {
            let result = async {
                let endpoints = Endpoint::parse(&address)?;
                let mut last = rex_client::Error::Protocol("no addresses".into());
                for endpoint in endpoints {
                    let attempt = async {
                        let (control, _w, _events) = Control::connect(&endpoint, client_info()).await?;
                        control.call("server.status", json!({})).await
                    };
                    match tokio::time::timeout(Duration::from_secs(15), attempt).await {
                        Ok(Ok(status)) => return Ok(json!({"endpoint": endpoint.display(), "status": status})),
                        Ok(Err(e)) => last = e,
                        Err(_) => last = rex_client::Error::Protocol(format!("timed out reaching {}", endpoint.display())),
                    }
                }
                Err(last)
            }
            .await;
            let (ok, value) = match result {
                Ok(v) => (true, v),
                Err(e) => (false, json!({"error": e.to_string()})),
            };
            let id = QString::from(&id);
            let value = QString::from(&value.to_string());
            let _ = qt.queue(move |ws| ws.reply(id, ok, value));
        });
    }

    async fn host_msg(&mut self, msg: HostMsg) {
        let (key, generation) = match &msg {
            HostMsg::Ready { key, generation, .. }
            | HostMsg::Event { key, generation, .. }
            | HostMsg::Lost { key, generation, .. }
            | HostMsg::Failed { key, generation, .. } => (key.clone(), *generation),
        };
        if self.slot(&key).is_none_or(|s| s.generation != generation) {
            return;
        }
        match msg {
            HostMsg::Ready { control, endpoint, boot, status, .. } => self.ready(&key, control, endpoint, boot, status).await,
            HostMsg::Event { event, .. } => self.event(&key, event).await,
            HostMsg::Lost { error, .. } => {
                if let Some(slot) = self.slot_mut(&key) {
                    slot.phase = "reconnecting";
                    slot.error = error;
                }
                self.publish_hosts();
            }
            HostMsg::Failed { error, .. } => {
                if let Some(slot) = self.slot_mut(&key) {
                    // A host we had keeps "reconnecting"; one we never reached is offline.
                    if slot.phase != "reconnecting" {
                        slot.phase = "offline";
                    }
                    slot.error = error;
                }
                self.publish_hosts();
            }
        }
    }

    async fn ready(&mut self, key: &str, control: Control, endpoint: Endpoint, boot: Value, status: Value) {
        let local_host_id = self.slot(LOCAL).map(|s| s.status["host_id"].clone()).unwrap_or(Value::Null);
        // Two saved hosts can lead to the same server; list its sessions once.
        let duplicate_of = self
            .slots
            .iter()
            .find(|s| s.key != key && !s.local() && s.listed() && !status["host_id"].is_null() && s.status["host_id"] == status["host_id"])
            .map(|s| s.label.clone());
        let theme = self.theme.clone();
        let Some(slot) = self.slot_mut(key) else { return };
        slot.status = status;
        slot.error.clear();
        // A saved host whose address leads back to this machine.
        if !slot.local() && !local_host_id.is_null() && slot.status["host_id"] == local_host_id {
            slot.phase = "this_computer";
            slot.state = None;
            self.publish_hosts();
            self.publish_sessions();
            return;
        }
        if let Some(other) = duplicate_of {
            slot.phase = "duplicate";
            slot.error = other;
            slot.state = None;
            self.publish_hosts();
            self.publish_sessions();
            return;
        }
        slot.phase = "online";
        let local = slot.local();
        match slot.state.as_mut() {
            Some(st) => st.rebind(control, endpoint, &boot),
            None => {
                let mut st = State::new(control, endpoint, local);
                st.rebind(st.control.clone(), st.endpoint.clone(), &boot);
                slot.state = Some(st);
            }
        }
        let st = slot.state.as_mut().unwrap();
        if let Some(theme) = theme {
            st.theme = Some(theme);
        }
        if local && st.order.is_empty() {
            // A fresh server: make a first session with one shell.
            let created = st
                .control
                .call("session.create", json!({"initial_windows": [{"layout": {"block": {"flavor": SHELL}}}]}))
                .await;
            if let Ok(created) = created
                && let Some(id) = created["session_id"].as_str()
            {
                let _ = st.attach(id).await;
            }
            st.refresh_order().await;
        }

        if key == self.active {
            let st = self.state_mut(key).unwrap();
            let current = st.current.clone();
            if !current.is_empty() && st.views.contains_key(&current) {
                st.show_current().await;
                st.resync_sizes().await;
            } else {
                st.current.clear();
                self.ensure_shown().await;
            }
        } else {
            let st = self.state_mut(key).unwrap();
            for (id, _) in st.order.clone() {
                st.lookup_titles(&id).await;
            }
            st.dirty.sessions = true;
            st.dirty.blocks = true;
            // Nothing was shown yet (the local server isn't up): show this host.
            let active_has = self.slot(&self.active.clone()).is_some_and(|s| s.listed());
            if !active_has {
                self.ensure_shown().await;
            } else if !self.user_switched && self.host_of_session(&self.preferred.clone()).as_deref() == Some(key) {
                // The remembered session lives on a host that came up after
                // the local one; show it unless the user has moved on.
                let preferred = self.preferred.clone();
                let _ = self.show(key, &preferred).await;
            }
        }
        if local {
            self.sync_hosts().await;
        }
        self.publish_hosts();
    }

    async fn event(&mut self, key: &str, event: Event) {
        match event.kind.as_str() {
            "hosts_changed" if key == LOCAL => {
                self.sync_hosts().await;
                return;
            }
            "tailscale_status_changed" => {
                if let Some(slot) = self.slot_mut(key) {
                    let ts = event.payload.get("tailscale").cloned().unwrap_or(event.payload.clone());
                    slot.status["tailscale"] = ts;
                }
                self.publish_hosts();
                return;
            }
            _ => {}
        }
        let was_current = self.state_mut(key).map(|st| st.current.clone());
        if let Some(st) = self.state_mut(key) {
            st.handle_event(event).await;
        }
        let now_current = self.state_mut(key).map(|st| st.current.clone());
        if key == self.active && was_current != now_current && now_current.as_deref() == Some("") {
            self.ensure_shown().await;
        }
    }

    /// Match the slots to the local server's host list.
    async fn sync_hosts(&mut self) {
        let Some(control) = self.slot(LOCAL).and_then(|s| s.state.as_ref()).map(|st| st.control.clone()) else { return };
        let Ok(list) = control.call("hosts.list", json!({})).await else { return };
        let hosts: Vec<Value> = list["hosts"].as_array().cloned().unwrap_or_default();
        let mut seen = HashSet::new();
        for host in hosts {
            let Some(id) = host["id"].as_str().map(str::to_string) else { continue };
            seen.insert(id.clone());
            let label = host["label"].as_str().unwrap_or_default().to_string();
            let endpoints: Vec<String> = host["endpoints"]
                .as_array()
                .into_iter()
                .flatten()
                .filter_map(|e| e.as_str().map(str::to_string))
                .collect();
            match self.slot_mut(&id) {
                Some(slot) if slot.endpoints == endpoints => {
                    slot.label = label;
                    slot.record = host;
                }
                Some(_) => {
                    // The address changed: start over with a new connection.
                    self.drop_slot(&id).await;
                    self.add_slot(id, host, label, endpoints);
                }
                None => self.add_slot(id, host, label, endpoints),
            }
        }
        let gone: Vec<String> =
            self.slots.iter().filter(|s| !s.local() && !seen.contains(&s.key)).map(|s| s.key.clone()).collect();
        for key in gone {
            self.drop_slot(&key).await;
        }
        self.slots.sort_by_key(|s| (!s.local(), s.label.to_lowercase()));
        self.publish_hosts();
        self.publish_sessions();
    }

    async fn drop_slot(&mut self, key: &str) {
        self.slots.retain(|s| s.key != key);
        if self.active == key {
            self.active = LOCAL.into();
            if let Some(st) = self.state_mut(LOCAL) {
                st.current.clear();
            }
            self.ensure_shown().await;
        }
    }

    // Publishing. Each host marks what changed; the hub merges and sends
    // only what's dirty, so typing doesn't re-serialize every view.

    fn publish_dirty(&mut self) {
        let active = self.active.clone();
        let (mut view, mut blocks, mut sessions) = (false, false, false);
        for slot in &mut self.slots {
            if let Some(st) = slot.state.as_mut() {
                if slot.key == active && st.dirty.view {
                    view = true;
                }
                blocks |= st.dirty.blocks;
                sessions |= st.dirty.sessions;
                st.dirty = Dirty::default();
            }
        }
        if view {
            self.publish_view();
        }
        if blocks {
            self.publish_blocks();
        }
        if sessions {
            self.publish_sessions();
        }
        self.publish_status();
    }

    fn publish_all(&mut self) {
        self.publish_view();
        self.publish_blocks();
        self.publish_sessions();
        self.publish_hosts();
        self.publish_status();
    }

    fn publish_status(&mut self) {
        let phase = self.slot(&self.active).map(|s| (s.phase, s.error.clone()));
        let status = match phase {
            Some(("online", _)) => "connected".to_string(),
            Some(("reconnecting", _)) => "reconnecting".to_string(),
            Some(("offline", e)) if !e.is_empty() => format!("error: {e}"),
            _ => "connecting".to_string(),
        };
        if status == self.published_status {
            return;
        }
        self.published_status = status.clone();
        let label = self.slot(&self.active).map(|s| s.label.clone()).unwrap_or_default();
        let (status, label, key) = (QString::from(&status), QString::from(&label), QString::from(&self.active));
        let _ = self.qt.queue(move |mut ws| {
            ws.as_mut().set_host_label(label);
            ws.as_mut().set_host_key(key);
            ws.set_status(status);
        });
    }

    fn publish_view(&mut self) {
        let active = self.active.clone();
        let (view, session) = self
            .slot(&active)
            .and_then(|s| s.state.as_ref())
            .map(|st| (st.view().to_string(), st.current.clone()))
            .unwrap_or_else(|| ("null".into(), String::new()));
        let label = self.slot(&active).map(|s| s.label.clone()).unwrap_or_default();
        let (view, session, key, label) =
            (QString::from(&view), QString::from(&session), QString::from(&active), QString::from(&label));
        let _ = self.qt.queue(move |mut ws| {
            ws.as_mut().set_host_key(key);
            ws.as_mut().set_host_label(label);
            ws.as_mut().set_session_id(session);
            ws.set_view_json(view);
        });
    }

    fn publish_blocks(&mut self) {
        let mut all = serde_json::Map::new();
        for slot in &self.slots {
            if let Some(st) = &slot.state {
                for (id, info) in &st.blocks {
                    let mut info = info.clone();
                    info["host"] = json!(slot.key);
                    all.insert(id.clone(), info);
                }
            }
        }
        let blocks = QString::from(&Value::Object(all).to_string());
        let _ = self.qt.queue(move |ws| ws.set_blocks_json(blocks));
    }

    /// Every session on every host, each tagged with its host.
    fn publish_sessions(&mut self) {
        let mut sessions = Vec::new();
        for slot in self.slots.iter().filter(|s| s.listed()) {
            let st = slot.state.as_ref().unwrap();
            for mut s in st.session_values() {
                s["host"] = json!(slot.key);
                s["host_label"] = json!(slot.label);
                s["host_local"] = json!(slot.local());
                s["host_online"] = json!(slot.phase == "online");
                sessions.push(s);
            }
        }
        let active = self.active.clone();
        let session = self.slot(&active).and_then(|s| s.state.as_ref()).map(|st| st.current.clone()).unwrap_or_default();
        let sessions = QString::from(&Value::Array(sessions).to_string());
        let session = QString::from(&session);
        let _ = self.qt.queue(move |mut ws| {
            ws.as_mut().set_session_id(session);
            ws.set_sessions_json(sessions);
        });
    }

    fn publish_hosts(&mut self) {
        let hosts: Vec<Value> = self
            .slots
            .iter()
            .map(|slot| {
                let st = slot.state.as_ref();
                json!({
                    "key": slot.key,
                    "id": if slot.local() { Value::Null } else { json!(slot.key) },
                    "label": slot.label,
                    "local": slot.local(),
                    "endpoints": slot.endpoints,
                    "icon": slot.record["icon"],
                    "source": slot.record["source"],
                    "record": slot.record,
                    "state": slot.phase,
                    "error": slot.error,
                    "endpoint": st.map(|st| st.endpoint.display()),
                    "status": slot.status,
                    "session_count": st.map(|st| st.order.len()).unwrap_or(0),
                })
            })
            .collect();
        let hosts = QString::from(&Value::Array(hosts).to_string());
        let _ = self.qt.queue(move |ws| ws.set_hosts_json(hosts));
    }
}
