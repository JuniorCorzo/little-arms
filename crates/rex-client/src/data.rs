use std::time::Duration;

use base64::Engine;
use futures_util::{SinkExt, StreamExt};
use tokio::sync::mpsc;
use tokio_tungstenite::tungstenite::Message;

use crate::{Endpoint, Error, Result};

const HELLO: u8 = 0x01;
const WELCOME: u8 = 0x81;
const REJECT: u8 = 0x82;

/// How long a closing stream waits for its close frame to go out.
const CLOSE_TIMEOUT: Duration = Duration::from_secs(1);

/// An open `rex.data.terminal.v1` stream. The bytes are a Ghostty snapshot
/// followed by VT output, with Rex's own `ESC _ rex1;<nonce>;<json> ESC \`
/// messages in place. Dropping it closes the stream's socket.
pub struct TerminalStream {
    pub nonce: u64,
    pub reconnect_token: [u8; 16],
    pub chunks: mpsc::UnboundedReceiver<Vec<u8>>,
}

/// Open a terminal data stream with a ticket from `data.connect` or
/// `session.bootstrap`.
pub async fn open_terminal_stream(endpoint: &Endpoint, ticket_b64: &str) -> Result<TerminalStream> {
    let ticket = base64::engine::general_purpose::URL_SAFE_NO_PAD
        .decode(ticket_b64.trim_end_matches('='))
        .map_err(|e| Error::Protocol(format!("bad ticket: {e}")))?;
    if ticket.len() != 16 {
        return Err(Error::Protocol(format!("ticket is {} bytes, expected 16", ticket.len())));
    }

    let ws = endpoint.websocket("/api/data", "rex.data.terminal.v1").await?;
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
        loop {
            // Stop as soon as the stream is dropped, not at the next frame:
            // an idle terminal may never send one.
            let msg = tokio::select! {
                msg = source.next() => msg,
                _ = tx.closed() => break,
            };
            match msg {
                Some(Ok(Message::Binary(b))) => {
                    if tx.send(b.to_vec()).is_err() {
                        break;
                    }
                }
                Some(Ok(Message::Close(_)) | Err(_)) | None => break,
                // Reading answers pings; the server ignores anything else we send.
                Some(Ok(_)) => {}
            }
        }
        // Say goodbye, but don't let a stuck server keep the socket open.
        let _ = tokio::time::timeout(CLOSE_TIMEOUT, sink.close()).await;
    });

    Ok(TerminalStream { nonce, reconnect_token, chunks })
}

#[cfg(test)]
mod tests {
    use super::*;
    use tokio::net::UnixListener;
    use tokio::sync::oneshot;

    /// A server that welcomes one stream, sends a chunk, then goes quiet.
    /// It reports when the client's socket closes.
    #[allow(clippy::result_large_err)] // tungstenite's handshake callback type
    async fn quiet_server(path: &std::path::Path) -> oneshot::Receiver<()> {
        let listener = UnixListener::bind(path).unwrap();
        let (closed_tx, closed) = oneshot::channel();
        tokio::spawn(async move {
            let (stream, _) = listener.accept().await.unwrap();
            use tokio_tungstenite::tungstenite::handshake::server::{Request, Response};
            let echo = |_: &Request, mut resp: Response| {
                resp.headers_mut().insert("Sec-WebSocket-Protocol", "rex.data.terminal.v1".parse().unwrap());
                Ok(resp)
            };
            let mut ws = tokio_tungstenite::accept_hdr_async(stream, echo).await.unwrap();
            let _hello = ws.next().await;
            let mut welcome = vec![0u8; 32];
            welcome[0] = WELCOME;
            ws.send(Message::binary(welcome)).await.unwrap();
            ws.send(Message::binary(b"hi".to_vec())).await.unwrap();
            // Nothing more to send; wait for the client to go.
            while let Some(Ok(msg)) = ws.next().await {
                if msg.is_close() {
                    break;
                }
            }
            let _ = closed_tx.send(());
        });
        closed
    }

    #[tokio::test]
    async fn dropping_an_idle_stream_closes_its_socket() {
        let dir = std::env::temp_dir().join(format!("rex-client-data-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&dir);
        std::fs::create_dir_all(&dir).unwrap();
        let path = dir.join("server.sock");
        let closed = quiet_server(&path).await;

        let ticket = base64::engine::general_purpose::URL_SAFE_NO_PAD.encode([7u8; 16]);
        let mut stream = open_terminal_stream(&Endpoint::Unix(path), &ticket).await.unwrap();
        assert_eq!(stream.chunks.recv().await.unwrap(), b"hi");

        // The server sends nothing more, so only the drop can end the reader.
        drop(stream);
        tokio::time::timeout(Duration::from_secs(5), closed).await.expect("socket still open").unwrap();
        let _ = std::fs::remove_dir_all(&dir);
    }
}
