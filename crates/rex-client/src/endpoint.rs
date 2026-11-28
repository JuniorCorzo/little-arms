use std::path::PathBuf;
use std::time::Duration;

use crate::{Endpoint, Error, Result};

/// The local personal server's socket: `$REX_SERVER` when it names a Unix
/// socket, else `$XDG_RUNTIME_DIR/rex/server.sock`.
pub fn local_socket_path() -> PathBuf {
    local_socket_path_from(std::env::var("REX_SERVER").ok().as_deref(), std::env::var("XDG_RUNTIME_DIR").ok().as_deref())
}

fn local_socket_path_from(rex_server: Option<&str>, runtime_dir: Option<&str>) -> PathBuf {
    if let Some(server) = rex_server.map(str::trim) {
        if let Some((scheme, path)) = server.split_once("://")
            && scheme.eq_ignore_ascii_case("unix")
            && let Ok(decoded) = crate::transport::parse_unix_uri_path(path)
        {
            return decoded;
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
    std::env::var("REX_SERVER").ok().is_some_and(|s| !s.trim().is_empty())
}

fn parse_env_server(rex_server: Option<&str>) -> Result<Option<Vec<Endpoint>>> {
    let Some(server) = rex_server.map(str::trim).filter(|s| !s.is_empty()) else {
        return Ok(None);
    };
    Ok(Some(Endpoint::parse(server)?))
}

/// Endpoints for the startup server: `$REX_SERVER` parsed the way `rex -S`
/// does when set and non-empty, else the personal Unix socket (starting it
/// with `rex server start` if needed).
pub async fn local_endpoints() -> Result<Vec<Endpoint>> {
    if let Some(endpoints) = parse_env_server(std::env::var("REX_SERVER").ok().as_deref())? {
        if let [Endpoint::Unix(path)] = endpoints.as_slice()
            && tokio::net::UnixStream::connect(path).await.is_err()
        {
            return Err(Error::Protocol(format!("no Rex server at {}", path.display())));
        }
        return Ok(endpoints);
    }
    Ok(vec![Endpoint::Unix(ensure_local_server().await?)])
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

/// Locate the local `rex` CLI binary: `rex` on `PATH`, falling back to
/// `$HOME/.local/bin/rex` (matching SSH dialing) when present.
pub fn local_rex_program() -> PathBuf {
    resolve_local_rex_program(
        std::env::var_os("PATH").as_deref(),
        std::env::var_os("HOME").map(|h| PathBuf::from(h).join(".local/bin/rex")).as_deref(),
    )
}

fn resolve_local_rex_program(path_env: Option<&std::ffi::OsStr>, home_fallback: Option<&std::path::Path>) -> PathBuf {
    if let Some(paths) = path_env {
        for dir in std::env::split_paths(paths) {
            let candidate = dir.join("rex");
            if candidate.is_file() {
                return candidate;
            }
        }
    }
    if let Some(fallback) = home_fallback
        && fallback.is_file()
    {
        return fallback.to_path_buf();
    }
    PathBuf::from("rex")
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

    let status = tokio::process::Command::new(local_rex_program())
        .args(["server", "start", "--json"])
        .stdout(std::process::Stdio::null())
        .status()
        .await
        .map_err(|e| {
            if e.kind() == std::io::ErrorKind::NotFound {
                Error::LocalServerMissing
            } else {
                Error::Protocol(format!("couldn't run `rex server start`: {e}"))
            }
        })?;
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
        assert_eq!(
            local_socket_path_from(Some("UNIX:///tmp/edge%20socket.sock"), Some("/run/u")),
            PathBuf::from("/tmp/edge socket.sock")
        );
        assert_eq!(local_socket_path_from(Some("/tmp/a.sock"), Some("/run/u")), PathBuf::from("/tmp/a.sock"));
        assert_eq!(local_socket_path_from(None, Some("/run/u")), PathBuf::from("/run/u/rex/server.sock"));
    }

    #[test]
    fn parses_env_server_endpoints() {
        assert_eq!(parse_env_server(None).unwrap(), None);
        assert_eq!(parse_env_server(Some("   ")).unwrap(), None);
        assert_eq!(
            parse_env_server(Some("http://127.0.0.1:7297/edge")).unwrap(),
            Some(vec![Endpoint::Web { base: "http://127.0.0.1:7297/edge".into() }])
        );
        assert_eq!(
            parse_env_server(Some("unix:///tmp/edge%20socket.sock")).unwrap(),
            Some(vec![Endpoint::Unix(PathBuf::from("/tmp/edge socket.sock"))])
        );
        assert!(parse_env_server(Some("unix:///tmp/a%ZZ.sock")).is_err());
        assert!(parse_env_server(Some("ws://127.0.0.1:7297/edge")).is_err());
    }

    #[test]
    fn resolves_local_rex_program_with_fallback() {
        let dir = std::env::temp_dir().join(format!("la-rex-bin-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&dir);
        let fallback_dir = dir.join("local_bin");
        let path_dir = dir.join("path_bin");
        std::fs::create_dir_all(&fallback_dir).unwrap();
        std::fs::create_dir_all(&path_dir).unwrap();
        let fallback = fallback_dir.join("rex");
        let on_path = path_dir.join("rex");

        // Neither exists -> bare "rex" so spawning surfaces ErrorKind::NotFound.
        assert_eq!(resolve_local_rex_program(Some(path_dir.as_os_str()), Some(&fallback)), PathBuf::from("rex"));

        // Fallback exists when PATH doesn't contain rex.
        std::fs::write(&fallback, "").unwrap();
        assert_eq!(resolve_local_rex_program(Some(path_dir.as_os_str()), Some(&fallback)), fallback);

        // PATH takes precedence when present.
        std::fs::write(&on_path, "").unwrap();
        assert_eq!(resolve_local_rex_program(Some(path_dir.as_os_str()), Some(&fallback)), on_path);

        let _ = std::fs::remove_dir_all(&dir);
    }
}
