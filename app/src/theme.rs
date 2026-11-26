//! Design tokens from Omarchy: the same sources Omarchy's own shell reads
//! (`colors.toml`, `shell.toml`, and Hyprland's rounding/gaps/animations),
//! refreshed live on theme switches and Hyprland config reloads.

use std::io::{BufRead, BufReader};
use std::path::PathBuf;
use std::pin::Pin;
use std::process::Command;
use std::sync::atomic::{AtomicBool, AtomicU64, Ordering};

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
        /// Settings > Themes: follow Omarchy's theme, or use the built-in one.
        #[qinvokable]
        #[cxx_name = "setFollowOmarchy"]
        fn set_follow_omarchy(self: Pin<&mut Theme>, follow: bool);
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
        // The first read stays on the Qt thread, so the first frame already
        // has the theme. Later ones run in the background.
        self.as_mut().reload_now();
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
                    reload_from(&watch_qt);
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
                    reload_from(&qt);
                }
            }
        });
    }
}

static FOLLOW_OMARCHY: AtomicBool = AtomicBool::new(true);
/// Counts reads, so a slow one can't overwrite a newer one.
static READS: AtomicU64 = AtomicU64::new(0);

/// Read the tokens on this thread (not the Qt one: it reads files and runs
/// omarchy-font-current and hyprctl) and hand them to the Qt thread.
fn reload_from(qt: &cxx_qt::CxxQtThread<qobject::Theme>) {
    let read = READS.fetch_add(1, Ordering::SeqCst) + 1;
    let text = read_tokens().to_string();
    let _ = qt.queue(move |theme| {
        if READS.load(Ordering::SeqCst) == read {
            theme.apply(&text);
        }
    });
}

impl qobject::Theme {
    /// Settings > Themes. Read right away, as before, so the switch shows
    /// on the next frame; it only happens when the setting changes.
    pub fn set_follow_omarchy(self: Pin<&mut Self>, follow: bool) {
        if FOLLOW_OMARCHY.swap(follow, Ordering::Relaxed) != follow {
            self.reload_now();
        }
    }

    /// Re-read the theme in the background.
    pub fn reload(self: Pin<&mut Self>) {
        let qt = self.qt_thread();
        std::thread::spawn(move || reload_from(&qt));
    }

    fn reload_now(self: Pin<&mut Self>) {
        READS.fetch_add(1, Ordering::SeqCst);
        let text = read_tokens().to_string();
        self.apply(&text);
    }

    fn apply(self: Pin<&mut Self>, text: &str) {
        let text = QString::from(text);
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

/// Tokens as one JSON object for QML. The defaults are our own dark theme,
/// tuned to sit where Rex's does: a near-black window with slightly lighter
/// pane cards. Omarchy's colors replace them when present.
fn read_tokens() -> Value {
    let mut t = json!({
        "omarchy": false,
        "mode": "dark",
        "background": "#0e1116", "darkBackground": "#0a0d12", "darkerBackground": "#07090d",
        "lighterBackground": "#1e2023",
        "foreground": "#e7edf3", "darkForeground": "#8b9096", "lightForeground": "#d4dae0",
        "brightForeground": "#f4f7fa",
        "accent": "#3262c0", "muted": "#4a4e55", "selection": "#2b3a55",
        "palette": ["#1b1e23", "#ef6b73", "#8fcf7a", "#e8c46c", "#6ea2f7", "#c08cf0", "#62c7d9", "#d4dae0",
                    "#4a4e55", "#ff8b92", "#a7e08f", "#f3d58a", "#8db8ff", "#d4a8f7", "#86dbe9", "#f4f7fa"],
        "radius": 10, "hyprRadius": 0, "roundingPower": 2.0, "gaps": 8, "borderSize": 1,
        "reduceMotion": false,
        "uiFont": "Adwaita Sans", "monoFont": "monospace", "monoSize": 13, "baseSize": 12,
        "controlFill": 0.05, "controlBorder": 0.12,
    });
    let obj = t.as_object_mut().unwrap();

    if let Some(dir) = omarchy_current() {
        // Settings > Themes can swap Omarchy's colors for the built-in ones;
        // fonts, sizes and corners still follow Omarchy.
        let follow = FOLLOW_OMARCHY.load(Ordering::Relaxed);
        if let Ok(name) = std::fs::read_to_string(dir.join("theme.name")) {
            obj.insert("themeName".into(), name.trim().into());
        }
        let theme = dir.join("theme");
        if let Some(colors) = std::fs::read_to_string(theme.join("colors.toml"))
            .ok()
            .filter(|_| follow)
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
                .filter(|_| follow)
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
        obj.insert("hyprRadius".into(), v.into());
    }
    if let Some(v) = hypr_option("decoration:rounding_power").and_then(|v| v["float"].as_f64()) {
        obj.insert("roundingPower".into(), v.into());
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

    derive_surfaces(obj);
    let theme_args = terminal_theme_args(obj);
    obj.insert("terminalTheme".into(), theme_args);
    t
}

fn parse_rgb(hex: &str) -> Option<(f64, f64, f64)> {
    let h = hex.trim_start_matches('#');
    if h.len() < 6 {
        return None;
    }
    let n = u32::from_str_radix(&h[..6], 16).ok()?;
    Some((((n >> 16) & 0xff) as f64, ((n >> 8) & 0xff) as f64, (n & 0xff) as f64))
}

fn mix(a: &str, b: &str, t: f64) -> String {
    match (parse_rgb(a), parse_rgb(b)) {
        (Some(a), Some(b)) => {
            let f = |x: f64, y: f64| (x + (y - x) * t).round().clamp(0.0, 255.0) as u8;
            format!("#{:02x}{:02x}{:02x}", f(a.0, b.0), f(a.1, b.1), f(a.2, b.2))
        }
        _ => a.to_string(),
    }
}

fn luminance(hex: &str) -> f64 {
    parse_rgb(hex).map(|(r, g, b)| (0.2126 * r + 0.7152 * g + 0.0722 * b) / 255.0).unwrap_or(0.0)
}

/// Every surface Rex draws, as a mix of the pane color toward the text color.
/// The ratios come from measuring Rex for Mac's dark theme, so a theme with
/// Rex's colors comes out with Rex's surfaces, and any other theme (light
/// ones too) gets the same relationships.
fn derive_surfaces(obj: &mut Map<String, Value>) {
    let card = obj["background"].as_str().unwrap_or("#0e1116").to_string();
    let chrome = obj["darkBackground"].as_str().unwrap_or("#0a0d12").to_string();
    let fg = obj["foreground"].as_str().unwrap_or("#e7edf3").to_string();
    let accent = obj["accent"].as_str().unwrap_or("#3262c0").to_string();
    let surfaces = [
        ("chrome", chrome.clone()),
        ("card", card.clone()),
        ("cardBorder", mix(&card, &fg, 0.11)),
        ("container", mix(&card, &fg, 0.075)),
        ("containerActive", mix(&card, &fg, 0.14)),
        ("field", mix(&card, &fg, 0.175)),
        ("popoverBorder", mix(&card, &fg, 0.26)),
        ("divider", mix(&card, &fg, 0.24)),
        ("windowBorder", mix(&chrome, &fg, 0.22)),
        ("text", fg.clone()),
        ("textSecondary", mix(&fg, &card, 0.42)),
        ("textTertiary", mix(&fg, &card, 0.6)),
        ("onAccent", if luminance(&accent) > 0.6 { chrome.clone() } else { "#ffffff".to_string() }),
    ];
    for (k, v) in surfaces {
        obj.insert(k.into(), v.into());
    }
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
