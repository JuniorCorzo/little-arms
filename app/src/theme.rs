//! Design tokens from Omarchy: the same sources Omarchy's own shell reads
//! (`colors.toml`, `shell.toml`, and Hyprland's rounding/gaps/animations),
//! refreshed live on theme switches and Hyprland config reloads.

use std::io::{BufRead, BufReader};
use std::path::PathBuf;
use std::pin::Pin;
use std::process::Command;

use cxx_qt::{CxxQtType, Threading};
use cxx_qt_lib::QString;
use serde_json::{json, Map, Value};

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
        #[qproperty(QString, tokens_json, cxx_name = "tokensJson")]
        type Theme = super::ThemeRust;

        #[qinvokable]
        fn reload(self: Pin<&mut Theme>);
    }

    impl cxx_qt::Threading for Theme {}
    impl cxx_qt::Initialize for Theme {}
}

#[derive(Default)]
pub struct ThemeRust {
    tokens_json: QString,
}

impl cxx_qt::Initialize for qobject::Theme {
    fn initialize(mut self: Pin<&mut Self>) {
        self.as_mut().reload();
        let qt = self.qt_thread();

        // Theme switches replace ~/.local/state/omarchy/current/theme and
        // rewrite theme.name next to it.
        let watch_qt = qt.clone();
        std::thread::spawn(move || {
            use notify::{RecursiveMode, Watcher};
            let Some(dir) = omarchy_current() else { return };
            let (tx, rx) = std::sync::mpsc::channel();
            let Ok(mut watcher) = notify::recommended_watcher(tx) else { return };
            if watcher.watch(&dir, RecursiveMode::NonRecursive).is_err() {
                return;
            }
            while let Ok(event) = rx.recv() {
                let relevant = event.map(|e| {
                    e.paths.iter().any(|p| {
                        p.file_name().is_some_and(|n| n == "theme.name" || n == "theme.generation" || n == "theme")
                    })
                });
                if relevant.unwrap_or(false) {
                    std::thread::sleep(std::time::Duration::from_millis(150));
                    while rx.try_recv().is_ok() {}
                    let _ = watch_qt.queue(|theme| theme.reload());
                }
            }
        });

        // Hyprland config reloads change rounding, gaps and animations.
        std::thread::spawn(move || {
            let (Ok(runtime), Ok(sig)) =
                (std::env::var("XDG_RUNTIME_DIR"), std::env::var("HYPRLAND_INSTANCE_SIGNATURE"))
            else {
                return;
            };
            let path = PathBuf::from(runtime).join("hypr").join(sig).join(".socket2.sock");
            let Ok(stream) = std::os::unix::net::UnixStream::connect(path) else { return };
            for line in BufReader::new(stream).lines() {
                let Ok(line) = line else { break };
                if line.starts_with("configreloaded") {
                    let _ = qt.queue(|theme| theme.reload());
                }
            }
        });
    }
}

impl qobject::Theme {
    pub fn reload(self: Pin<&mut Self>) {
        let tokens = read_tokens();
        let text = QString::from(&tokens.to_string());
        if self.rust().tokens_json != text {
            self.set_tokens_json(text);
        }
    }
}

fn omarchy_current() -> Option<PathBuf> {
    // For tests: point at a copy of Omarchy's state instead of the real one.
    if let Some(dir) = std::env::var_os("LITTLE_ARMS_OMARCHY_CURRENT") {
        let dir = PathBuf::from(dir);
        return dir.is_dir().then_some(dir);
    }
    let home = std::env::var("HOME").ok()?;
    let dir = PathBuf::from(home).join(".local/state/omarchy/current");
    dir.is_dir().then_some(dir)
}

fn hypr_option(name: &str) -> Option<Value> {
    let out = Command::new("hyprctl").args(["getoption", name, "-j"]).output().ok()?;
    if !out.status.success() {
        return None;
    }
    serde_json::from_slice(&out.stdout).ok()
}

fn first_hex(text: &str) -> Option<String> {
    // Hyprland gradients look like "rgba(7aa2f7ee) rgba(...) 45deg"; plain colors "#7aa2f7".
    if let Some(i) = text.find('#') {
        return text.get(i..i + 7).map(str::to_string);
    }
    if let Some(i) = text.find("rgb") {
        let inner = text[i..].split_once('(')?.1.split_once(')')?.0;
        if inner.len() >= 6 && inner.chars().take(6).all(|c| c.is_ascii_hexdigit()) {
            return Some(format!("#{}", &inner[..6]));
        }
    }
    None
}

/// Tokens as one JSON object for QML. Defaults are a dark palette close to
/// Rex's own look, used when not running on Omarchy.
fn read_tokens() -> Value {
    let mut t = json!({
        "omarchy": false,
        "mode": "dark",
        "background": "#16161e", "darkBackground": "#101014", "darkerBackground": "#0b0b0e",
        "lighterBackground": "#1f2029",
        "foreground": "#c8cdd8", "darkForeground": "#6b7085", "lightForeground": "#d8dce6",
        "brightForeground": "#eef0f5",
        "accent": "#4f8cff", "muted": "#3b3f51", "selection": "#2a2f45",
        "palette": ["#16161e", "#f7768e", "#9ece6a", "#e0af68", "#7aa2f7", "#bb9af7", "#7dcfff", "#c8cdd8",
                    "#3b3f51", "#ff7a93", "#b9f27c", "#ff9e64", "#7da6ff", "#bb9af7", "#0db9d7", "#eef0f5"],
        "radius": 10, "roundingPower": 2.0, "gaps": 6, "borderSize": 2,
        "reduceMotion": false,
        "uiFont": "Adwaita Sans", "monoFont": "monospace", "monoSize": 13, "baseSize": 12,
        "controlFill": 0.05, "controlBorder": 0.12,
    });
    let obj = t.as_object_mut().unwrap();

    if let Some(dir) = omarchy_current() {
        let theme = dir.join("theme");
        if let Some(colors) = std::fs::read_to_string(theme.join("colors.toml"))
            .ok()
            .and_then(|s| s.parse::<toml::Table>().ok())
        {
            obj.insert("omarchy".into(), true.into());
            let get = |k: &str| colors.get(k).and_then(|v| v.as_str()).map(str::to_string);
            for (key, name) in [
                ("background", "background"), ("darkBackground", "dark_background"),
                ("darkerBackground", "darker_background"), ("lighterBackground", "lighter_background"),
                ("foreground", "foreground"), ("darkForeground", "dark_foreground"),
                ("lightForeground", "light_foreground"), ("brightForeground", "bright_foreground"),
                ("accent", "accent"), ("muted", "muted"), ("selection", "selection"), ("mode", "mode"),
            ] {
                if let Some(v) = get(name) {
                    obj.insert(key.into(), v.into());
                }
            }
            // Same mapping as Omarchy's ghostty.conf.tpl.
            let order = [
                "background", "red", "green", "yellow", "blue", "magenta", "cyan", "foreground", "muted",
                "bright_red", "bright_green", "bright_yellow", "bright_blue", "bright_magenta", "bright_cyan",
                "bright_foreground",
            ];
            let defaults = obj["palette"].as_array().cloned().unwrap_or_default();
            let palette: Vec<Value> = order
                .iter()
                .enumerate()
                .map(|(i, k)| get(k).map(Value::from).unwrap_or_else(|| defaults[i].clone()))
                .collect();
            obj.insert("palette".into(), palette.into());
        }

        if let Some(shell) = std::fs::read_to_string(theme.join("shell.toml"))
            .ok()
            .and_then(|s| s.parse::<toml::Table>().ok())
        {
            if let Some(border) = shell
                .get("hyprland")
                .and_then(|h| h.get("active-border"))
                .and_then(|v| v.as_str())
                .and_then(first_hex)
            {
                obj.insert("accent".into(), border.into());
            }
            if let Some(controls) = shell.get("controls").and_then(|c| c.as_table()) {
                if let Some(a) = controls.get("normal-fill-alpha").and_then(|v| v.as_float()) {
                    obj.insert("controlFill".into(), a.into());
                }
                if let Some(a) = controls.get("normal-border-alpha").and_then(|v| v.as_float()) {
                    obj.insert("controlBorder".into(), (a * 0.5).into());
                }
            }
            if let Some(size) = shell.get("font").and_then(|f| f.get("base-size")).and_then(|v| v.as_integer()) {
                obj.insert("baseSize".into(), size.into());
            }
        }

        // Match the terminal size the user already picked in Ghostty (points -> px).
        if let Some(points) = std::env::var("HOME")
            .ok()
            .and_then(|h| std::fs::read_to_string(PathBuf::from(h).join(".config/ghostty/config")).ok())
            .and_then(|cfg| {
                cfg.lines()
                    .filter_map(|l| l.trim().strip_prefix("font-size"))
                    .filter_map(|rest| rest.trim_start().strip_prefix('=')?.trim().parse::<f64>().ok())
                    .next_back()
            })
        {
            obj.insert("monoSize".into(), (points * 4.0 / 3.0).round().into());
        }

        if let Ok(out) = Command::new("omarchy-font-current").output() {
            let family = String::from_utf8_lossy(&out.stdout).trim().to_string();
            if !family.is_empty() {
                obj.insert("monoFont".into(), family.into());
            }
        }
    }

    // Hyprland, Omarchy or not.
    if let Some(v) = hypr_option("decoration:rounding").and_then(|v| v["int"].as_i64()) {
        obj.insert("radius".into(), v.into());
    }
    if let Some(v) = hypr_option("decoration:rounding_power").and_then(|v| v["float"].as_f64()) {
        obj.insert("roundingPower".into(), v.into());
    }
    if let Some(v) = hypr_option("general:gaps_in").and_then(|v| {
        v["css"].as_str().and_then(|s| s.split_whitespace().next()?.parse::<i64>().ok()).or(v["int"].as_i64())
    }) {
        obj.insert("gaps".into(), v.into());
    }
    if let Some(v) = hypr_option("general:border_size").and_then(|v| v["int"].as_i64()) {
        obj.insert("borderSize".into(), v.into());
    }
    if let Some(v) = hypr_option("animations:enabled").and_then(|v| v["int"].as_i64()) {
        obj.insert("reduceMotion".into(), (v == 0).into());
    }

    // Overrides for screenshots and testing: LITTLE_ARMS_RADIUS=12 etc.
    if let Some(v) = std::env::var("LITTLE_ARMS_RADIUS").ok().and_then(|v| v.parse::<i64>().ok()) {
        obj.insert("radius".into(), v.into());
    }

    let theme_args = terminal_theme_args(obj);
    obj.insert("terminalTheme".into(), theme_args);
    t
}

/// The `com.superlogical.terminal.set_theme` arguments for these tokens.
fn terminal_theme_args(obj: &Map<String, Value>) -> Value {
    let palette: Vec<Value> = obj["palette"]
        .as_array()
        .map(|p| {
            p.iter()
                .enumerate()
                .filter_map(|(i, c)| c.as_str().map(|c| Value::from(format!("{i}={c}"))))
                .collect()
        })
        .unwrap_or_default();
    json!({
        "foreground": obj["foreground"],
        "background": obj["background"],
        "cursor": obj["brightForeground"],
        "palette": palette,
        "scheme": obj["mode"],
    })
}
