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

/// Whether `REX_SERVER` points somewhere other than the default socket, in
/// which case starting "the" personal server would start the wrong one.
fn custom_server() -> bool {
    std::env::var_os("REX_SERVER").is_some()
}

/// Wait up to `timeout` for the local socket to accept a connection.
pub async fn wait_for_local_server(timeout: Duration) -> Result<PathBuf> {
    let path = local_socket_path();
    let deadline = tokio::time::Instant::now() + timeout;
    loop {
        if tokio::net::UnixStream::connect(&path).await.is_ok() {
            return Ok(path);
        }
        if tokio::time::Instant::now() >= deadline {
            return Err(Error::Protocol(format!("no Rex server at {}", path.display())));
        }
        tokio::time::sleep(Duration::from_millis(100)).await;
    }
}

/// Make sure a local server is listening, starting a persistent one with
/// `rex server start` the way Rex.app does when the socket isn't there.
/// With `REX_SERVER` set, it only waits for that server to come back.
pub async fn ensure_local_server() -> Result<PathBuf> {
    let path = local_socket_path();
    if tokio::net::UnixStream::connect(&path).await.is_ok() {
        return Ok(path);
    }
    if custom_server() {
        return Err(Error::Protocol(format!("no Rex server at {}", path.display())));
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

    wait_for_local_server(Duration::from_secs(5)).await
}
