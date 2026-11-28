use std::path::PathBuf;
use std::time::Duration;

use crate::{Error, Result};

/// The local personal server's socket: `$REX_SERVER` when it names a Unix
/// socket, else `$XDG_RUNTIME_DIR/rex/server.sock`.
pub fn local_socket_path() -> PathBuf {
    local_socket_path_from(std::env::var("REX_SERVER").ok().as_deref(), std::env::var("XDG_RUNTIME_DIR").ok().as_deref())
}

fn local_socket_path_from(rex_server: Option<&str>, runtime_dir: Option<&str>) -> PathBuf {
    if let Some(server) = rex_server.map(str::trim) {
        if let Some((scheme, path)) = server.split_once("://")
            && scheme.eq_ignore_ascii_case("unix")
            && !path.is_empty()
        {
            return PathBuf::from(path);
        }
        if server.starts_with('/') {
            return PathBuf::from(server);
        }
    }
    let runtime = runtime_dir.filter(|s| !s.is_empty()).unwrap_or("/tmp");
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

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn resolves_local_socket_case_insensitively() {
        assert_eq!(local_socket_path_from(Some("unix:///tmp/a.sock"), Some("/run/u")), PathBuf::from("/tmp/a.sock"));
        assert_eq!(local_socket_path_from(Some("UNIX:///tmp/a.sock"), Some("/run/u")), PathBuf::from("/tmp/a.sock"));
        assert_eq!(local_socket_path_from(Some("Unix:///tmp/a.sock"), Some("/run/u")), PathBuf::from("/tmp/a.sock"));
        assert_eq!(local_socket_path_from(Some("/tmp/a.sock"), Some("/run/u")), PathBuf::from("/tmp/a.sock"));
        assert_eq!(local_socket_path_from(None, Some("/run/u")), PathBuf::from("/run/u/rex/server.sock"));
    }
}
