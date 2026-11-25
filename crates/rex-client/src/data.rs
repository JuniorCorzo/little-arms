use std::path::Path;

use base64::Engine;
use futures_util::{SinkExt, StreamExt};
use tokio::net::UnixStream;
use tokio::sync::mpsc;
use tokio_tungstenite::tungstenite::client::IntoClientRequest;
use tokio_tungstenite::tungstenite::http::HeaderValue;
use tokio_tungstenite::tungstenite::Message;

use crate::{Error, Result};

const HELLO: u8 = 0x01;
const WELCOME: u8 = 0x81;
const REJECT: u8 = 0x82;

/// An open `rex.data.terminal.v1` stream. The bytes are a Ghostty snapshot
/// followed by VT output, with Rex's own `ESC _ rex1;<nonce>;<json> ESC \`
/// messages in place.
pub struct TerminalStream {
    pub nonce: u64,
    pub reconnect_token: [u8; 16],
    pub chunks: mpsc::UnboundedReceiver<Vec<u8>>,
}

/// Open a terminal data stream with a ticket from `data.connect` or
/// `session.bootstrap`.
pub async fn open_terminal_stream(socket: &Path, ticket_b64: &str) -> Result<TerminalStream> {
    let ticket = base64::engine::general_purpose::URL_SAFE_NO_PAD
        .decode(ticket_b64.trim_end_matches('='))
        .map_err(|e| Error::Protocol(format!("bad ticket: {e}")))?;
    if ticket.len() != 16 {
        return Err(Error::Protocol(format!("ticket is {} bytes, expected 16", ticket.len())));
    }

    let stream = UnixStream::connect(socket).await?;
    let mut request = "ws://localhost/api/data".into_client_request()?;
    request
        .headers_mut()
        .insert("Sec-WebSocket-Protocol", HeaderValue::from_static("rex.data.terminal.v1"));
    let (ws, _) = tokio_tungstenite::client_async(request, stream).await?;
    let (mut sink, mut source) = ws.split();

    let mut hello = vec![HELLO];
    hello.extend_from_slice(&ticket);
    sink.send(Message::binary(hello)).await?;

    let welcome = loop {
        match source.next().await {
            Some(Ok(Message::Binary(b))) => break b,
            Some(Ok(Message::Close(frame))) => {
                return Err(Error::Protocol(format!("data connection closed: {frame:?}")));
            }
            Some(Ok(_)) => continue,
            Some(Err(e)) => return Err(e.into()),
            None => return Err(Error::Closed),
        }
    };
    match welcome.first() {
        Some(&WELCOME) if welcome.len() >= 32 => {}
        Some(&REJECT) => {
            let reason = welcome.get(1).copied().unwrap_or(0);
            return Err(Error::Protocol(format!("data stream rejected (reason 0x{reason:02x})")));
        }
        _ => return Err(Error::Protocol("malformed data WELCOME".into())),
    }
    let mut reconnect_token = [0u8; 16];
    reconnect_token.copy_from_slice(&welcome[1..17]);
    let nonce = u64::from_le_bytes(welcome[24..32].try_into().unwrap());

    let (tx, chunks) = mpsc::unbounded_channel();
    tokio::spawn(async move {
        // Keep the sink alive so pongs go out; the server ignores anything else we send.
        let _sink = sink;
        while let Some(msg) = source.next().await {
            match msg {
                Ok(Message::Binary(b)) => {
                    if tx.send(b.to_vec()).is_err() {
                        break;
                    }
                }
                Ok(Message::Close(_)) | Err(_) => break,
                Ok(_) => {}
            }
        }
    });

    Ok(TerminalStream { nonce, reconnect_token, chunks })
}
