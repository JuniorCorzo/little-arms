use std::path::PathBuf;
use std::time::Duration;

use crate::{Error, Result};

/// The local personal server's socket: `$REX_SERVER` when it names a Unix
/// socket, else `$XDG_RUNTIME_DIR/rex/server.sock`.
pub fn local_socket_path() -> PathBuf {
    if let Ok(server) = std::env::var("REX_SERVER") {
        if let Some(path) = server.strip_prefix("unix://") {
            return PathBuf::from(path);
        }
        if server.starts_with('/') {
            return PathBuf::from(server);
        }
    }
    let runtime = std::env::var("XDG_RUNTIME_DIR").unwrap_or_else(|_| "/tmp".into());
    PathBuf::from(runtime).join("rex/server.sock")
}

/// Make sure a local server is listening, starting a persistent one with
/// `rex server start` the way Rex.app does when the socket isn't there.
pub async fn ensure_local_server() -> Result<PathBuf> {
    let path = local_socket_path();
    if tokio::net::UnixStream::connect(&path).await.is_ok() {
        return Ok(path);
    }

    let status = tokio::process::Command::new("rex")
        .args(["server", "start", "--json"])
        .stdout(std::process::Stdio::null())
        .status()
        .await
        .map_err(|e| Error::Protocol(format!("couldn't run `rex server start`: {e}")))?;
    if !status.success() {
        return Err(Error::Protocol(format!("`rex server start` exited with {status}")));
    }

    for _ in 0..50 {
        if tokio::net::UnixStream::connect(&path).await.is_ok() {
            return Ok(path);
        }
        tokio::time::sleep(Duration::from_millis(100)).await;
    }
    Err(Error::Protocol(format!("no Rex server at {}", path.display())))
}
