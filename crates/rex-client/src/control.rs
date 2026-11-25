use std::collections::HashMap;
use std::path::Path;
use std::sync::atomic::{AtomicU64, Ordering};
use std::sync::{Arc, Mutex};

use futures_util::{SinkExt, StreamExt};
use serde::{Deserialize, Serialize};
use serde_json::{json, Value};
use tokio::net::UnixStream;
use tokio::sync::{mpsc, oneshot};
use tokio_tungstenite::tungstenite::client::IntoClientRequest;
use tokio_tungstenite::tungstenite::http::HeaderValue;
use tokio_tungstenite::tungstenite::Message;

use crate::{Error, Result};

/// The control API revision this client is written against.
pub const API_REVISION: u32 = 23;

/// What we tell the server about ourselves in `hello`.
#[derive(Debug, Clone, Serialize)]
pub struct ClientInfo {
    pub kind: String,
    pub platform: String,
    pub name: String,
    pub version: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub label: Option<String>,
}

#[derive(Debug, Clone, Deserialize)]
pub struct Welcome {
    pub protocol: String,
    #[serde(default)]
    pub api_revision: u32,
    #[serde(default)]
    pub client: Option<Value>,
}

/// A server event: `type` and `payload` from inside the event envelope.
#[derive(Debug, Clone)]
pub struct Event {
    pub seq: u64,
    pub kind: String,
    pub payload: Value,
}

type Pending = Arc<Mutex<HashMap<String, (String, oneshot::Sender<Result<(u64, Value)>>)>>>;

/// A `rex.control.v1` connection. Cheap to clone; every clone shares the
/// one WebSocket.
#[derive(Clone)]
pub struct Control {
    out: mpsc::UnboundedSender<Message>,
    pending: Pending,
    next_id: Arc<AtomicU64>,
}

impl Control {
    /// Connect over a Unix socket, say hello, and start reading. Events
    /// arrive on the returned receiver in `seq` order.
    pub async fn connect_unix(
        socket: &Path,
        info: ClientInfo,
    ) -> Result<(Control, Welcome, mpsc::UnboundedReceiver<Event>)> {
        let stream = UnixStream::connect(socket).await?;
        let mut request = "ws://localhost/api/control".into_client_request()?;
        request
            .headers_mut()
            .insert("Sec-WebSocket-Protocol", HeaderValue::from_static("rex.control.v1"));
        let (ws, _) = tokio_tungstenite::client_async(request, stream).await?;
        let (mut sink, mut source) = ws.split();

        let hello = json!({
            "type": "hello",
            "api_revision": API_REVISION,
            "client": info,
        });
        sink.send(Message::text(hello.to_string())).await?;

        let welcome: Welcome = loop {
            match source.next().await {
                Some(Ok(Message::Text(text))) => {
                    let v: Value = serde_json::from_str(&text)?;
                    if v["type"] != "welcome" {
                        return Err(Error::Protocol(format!("expected welcome, got {}", v["type"])));
                    }
                    break serde_json::from_value(v)?;
                }
                Some(Ok(Message::Close(frame))) => {
                    return Err(Error::Protocol(format!("closed before welcome: {frame:?}")));
                }
                Some(Ok(_)) => continue,
                Some(Err(e)) => return Err(e.into()),
                None => return Err(Error::Closed),
            }
        };
        if welcome.protocol != "rex.control.v1" {
            return Err(Error::Protocol(format!("unexpected protocol {}", welcome.protocol)));
        }

        let (out_tx, mut out_rx) = mpsc::unbounded_channel::<Message>();
        let (event_tx, event_rx) = mpsc::unbounded_channel();
        let pending: Pending = Arc::default();

        // Writer: everything outbound goes through one task so sends never interleave.
        tokio::spawn(async move {
            while let Some(msg) = out_rx.recv().await {
                if sink.send(msg).await.is_err() {
                    break;
                }
            }
        });

        // Reader: route responses to their callers and events to the channel.
        let reader_pending = pending.clone();
        tokio::spawn(async move {
            while let Some(msg) = source.next().await {
                let text = match msg {
                    Ok(Message::Text(text)) => text,
                    Ok(Message::Close(_)) | Err(_) => break,
                    Ok(_) => continue,
                };
                let Ok(v) = serde_json::from_str::<Value>(&text) else { continue };
                match v["type"].as_str() {
                    Some("response") => {
                        let id = v["id"].as_str().unwrap_or_default().to_string();
                        let entry = reader_pending.lock().unwrap().remove(&id);
                        if let Some((method, reply)) = entry {
                            let seq = v["seq"].as_u64().unwrap_or(0);
                            let result = if let Some(err) = v.get("error").filter(|e| !e.is_null()) {
                                Err(Error::Call {
                                    method,
                                    code: err["code"].as_str().unwrap_or("internal").into(),
                                    status: err["status"].as_u64().unwrap_or(500) as u16,
                                    message: err["message"].as_str().unwrap_or_default().into(),
                                })
                            } else {
                                Ok((seq, v.get("payload").cloned().unwrap_or(Value::Null)))
                            };
                            let _ = reply.send(result);
                        }
                    }
                    Some("event") => {
                        let inner = &v["payload"];
                        let event = Event {
                            seq: v["seq"].as_u64().unwrap_or(0),
                            kind: inner["type"].as_str().unwrap_or_default().to_string(),
                            payload: inner.get("payload").cloned().unwrap_or(Value::Null),
                        };
                        if event_tx.send(event).is_err() {
                            break;
                        }
                    }
                    _ => {} // Newer servers may add message types; skip them.
                }
            }
            // Fail everything still waiting so callers don't hang.
            for (_, (_, reply)) in reader_pending.lock().unwrap().drain() {
                let _ = reply.send(Err(Error::Closed));
            }
        });

        let control = Control { out: out_tx, pending, next_id: Arc::new(AtomicU64::new(1)) };
        Ok((control, welcome, event_rx))
    }

    /// Call a method and wait for its result.
    pub async fn call(&self, method: &str, payload: Value) -> Result<Value> {
        self.call_with_seq(method, payload).await.map(|(_, v)| v)
    }

    /// Call a method and also return the response's `seq`, for merging the
    /// result with events (apply only events with a higher seq).
    pub async fn call_with_seq(&self, method: &str, payload: Value) -> Result<(u64, Value)> {
        self.enqueue(method, payload)?.await.map_err(|_| Error::Closed)?
    }

    /// Queue a request on the socket right now, in call order, and return
    /// where its response will arrive. Ordered methods (keys, focus, layout)
    /// rely on this: the server runs them in the order they arrive.
    fn enqueue(&self, method: &str, payload: Value) -> Result<oneshot::Receiver<Result<(u64, Value)>>> {
        let id = self.next_id.fetch_add(1, Ordering::Relaxed).to_string();
        let (tx, rx) = oneshot::channel();
        self.pending.lock().unwrap().insert(id.clone(), (method.to_string(), tx));
        let mut request = json!({"type": "request", "id": id, "method": method});
        if !payload.is_null() {
            request["payload"] = payload;
        }
        if self.out.send(Message::text(request.to_string())).is_err() {
            self.pending.lock().unwrap().remove(&id);
            return Err(Error::Closed);
        }
        Ok(rx)
    }

    /// Send a request without waiting for the answer (keys, focus moves).
    /// It's queued before this returns, so calls keep their order.
    pub fn send(&self, method: &str, payload: Value) {
        let method = method.to_string();
        match self.enqueue(&method, payload) {
            Ok(rx) => {
                tokio::spawn(async move {
                    if let Ok(Err(e)) = rx.await {
                        eprintln!("little-arms: {e}");
                    }
                });
            }
            Err(e) => eprintln!("little-arms: {method}: {e}"),
        }
    }
}
