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
                // Changes only: reading theme.name on reload opens it, and an
                // open counting as a change would reload forever.
                let relevant = event.map(|e| {
                    !matches!(e.kind, notify::EventKind::Access(_))
                        && e.paths.iter().any(|p| {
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

fn xdg_config_home() -> Option<PathBuf> {
    if let Some(dir) = std::env::var_os("XDG_CONFIG_HOME").filter(|v| !v.is_empty()) {
        return Some(PathBuf::from(dir));
    }
    std::env::var_os("HOME").filter(|v| !v.is_empty()).map(|h| PathBuf::from(h).join(".config"))
}

fn unquote_ghostty(raw: &str) -> &str {
    // Ghostty strips a matching outer pair of double quotes without
    // interpreting backslash escapes inside them.
    raw.strip_prefix('"').and_then(|s| s.strip_suffix('"')).unwrap_or(raw)
}

/// Strip `_` separators only when they sit between digits of `radix`.
fn strip_digit_underscores(s: &str, radix: u32) -> Option<String> {
    let bytes = s.as_bytes();
    let mut out = String::with_capacity(s.len());
    for (i, &b) in bytes.iter().enumerate() {
        if b == b'_' {
            let prev = i.checked_sub(1).and_then(|j| bytes.get(j)).is_some_and(|&c| (c as char).is_digit(radix));
            let next = bytes.get(i + 1).is_some_and(|&c| (c as char).is_digit(radix));
            if !prev || !next {
                return None;
            }
        } else {
            out.push(b as char);
        }
    }
    Some(out)
}

/// Scale `val` by `2^exp` in bounded steps so large exponents do not overflow
/// or underflow intermediate powers of two.
fn scale_pow2(mut val: f64, mut exp: i64) -> f64 {
    if val == 0.0 {
        return val;
    }
    while exp > 512 {
        val *= 2.0_f64.powi(512);
        if !val.is_finite() {
            return val;
        }
        exp -= 512;
    }
    while exp < -512 {
        val *= 2.0_f64.powi(-512);
        if val == 0.0 {
            return val;
        }
        exp += 512;
    }
    val * 2.0_f64.powi(exp as i32)
}

/// Parse Ghostty's Zig `std.fmt.parseFloat` syntax (decimal or `0x`/`0X` hex
/// floats with optional `_` digit separators and `p`/`P` binary exponents).
fn parse_ghostty_float(s: &str) -> Option<f64> {
    if s.is_empty() || s.bytes().any(|b| b.is_ascii_whitespace()) {
        return None;
    }
    let (neg, rest) = match s.as_bytes().first() {
        Some(b'+') => (false, &s[1..]),
        Some(b'-') => (true, &s[1..]),
        _ => (false, s),
    };
    if matches!(rest.as_bytes().first(), Some(b'+' | b'-')) {
        return None;
    }
    if let Some(hex) = rest.strip_prefix("0x").or_else(|| rest.strip_prefix("0X")) {
        let (mantissa, exp) = match hex.find(['p', 'P']) {
            Some(i) => {
                let exp_raw = &hex[i + 1..];
                let (exp_neg, exp_digits) = match exp_raw.as_bytes().first() {
                    Some(b'+') => (false, &exp_raw[1..]),
                    Some(b'-') => (true, &exp_raw[1..]),
                    _ => (false, exp_raw),
                };
                let cleaned = strip_digit_underscores(exp_digits, 10)?;
                if cleaned.is_empty() || !cleaned.bytes().all(|b| b.is_ascii_digit()) {
                    return None;
                }
                let mag: i64 = cleaned.parse().ok()?;
                (&hex[..i], if exp_neg { mag.checked_neg()? } else { mag })
            }
            None => (hex, 0),
        };
        let (int_raw, frac_raw) = match mantissa.split_once('.') {
            Some((a, b)) if !b.contains('.') => (a, b),
            Some(_) => return None,
            None => (mantissa, ""),
        };
        let int_clean = strip_digit_underscores(int_raw, 16)?;
        let frac_clean = strip_digit_underscores(frac_raw, 16)?;
        if (int_clean.is_empty() && frac_clean.is_empty())
            || !int_clean.bytes().all(|b| b.is_ascii_hexdigit())
            || !frac_clean.bytes().all(|b| b.is_ascii_hexdigit())
        {
            return None;
        }
        // Keep up to 15 significant hex digits (60 bits > f64's 53-bit significand)
        // and fold remaining integer digits or leading fractional zeros into the
        // binary exponent so huge mantissas with offsetting `p` exponents don't overflow.
        let mut sig: u64 = 0;
        let mut kept = 0usize;
        let mut bit_exp: i64 = exp;
        for c in int_clean.chars() {
            let d = u64::from(c.to_digit(16)?);
            if kept == 0 {
                if d != 0 {
                    sig = d;
                    kept = 1;
                }
            } else if kept < 15 {
                sig = (sig << 4) | d;
                kept += 1;
            } else {
                bit_exp = bit_exp.saturating_add(4);
            }
        }
        for c in frac_clean.chars() {
            let d = u64::from(c.to_digit(16)?);
            if kept == 0 {
                bit_exp = bit_exp.saturating_sub(4);
                if d != 0 {
                    sig = d;
                    kept = 1;
                }
            } else if kept < 15 {
                sig = (sig << 4) | d;
                kept += 1;
                bit_exp = bit_exp.saturating_sub(4);
            }
        }
        let scaled = if kept == 0 { 0.0 } else { scale_pow2(sig as f64, bit_exp) };
        return Some(if neg { -scaled } else { scaled });
    }
    let cleaned = strip_digit_underscores(rest, 10)?;
    let val: f64 = cleaned.parse().ok()?;
    Some(if neg { -val } else { val })
}

fn resolve_ghostty_include(base_dir: &std::path::Path, spec: &str) -> Option<PathBuf> {
    resolve_ghostty_include_with_home(base_dir, spec, std::env::var_os("HOME").as_deref())
}

fn resolve_ghostty_include_with_home(
    base_dir: &std::path::Path,
    spec: &str,
    home: Option<&std::ffi::OsStr>,
) -> Option<PathBuf> {
    let trimmed = spec.trim();
    // Ghostty allows optional `?` before quotes (`?" path "`) or inside
    // quotes (`"? path "`), preserving whitespace inside quotes and after `?`.
    let (after_q, had_outer_q) = match trimmed.strip_prefix('?') {
        Some(rest) => (rest, true),
        None => (trimmed, false),
    };
    let unquoted = unquote_ghostty(after_q);
    let path_str = if had_outer_q {
        unquoted
    } else {
        unquoted.strip_prefix('?').unwrap_or(unquoted)
    };
    if path_str.is_empty() {
        return None;
    }
    if let Some(rest) = path_str.strip_prefix("~/") {
        let mut expanded = home.filter(|h| !h.is_empty())?.to_os_string();
        expanded.push("/");
        expanded.push(rest);
        return Some(PathBuf::from(expanded));
    }
    let p = PathBuf::from(path_str);
    if p.is_absolute() {
        // Ghostty keeps absolute include paths as spelled (preserving symlink
        // aliases for both nested relative base dirs and duplicate detection).
        Some(p)
    } else {
        // Relative includes follow symlinks via realpath so nested relative
        // includes resolve from the target file's directory and `./a` matches `a`.
        let joined = base_dir.join(p);
        Some(std::fs::canonicalize(&joined).unwrap_or(joined))
    }
}

fn parse_ghostty_file(path: &std::path::Path, points: &mut Option<f64>, includes: &mut Vec<PathBuf>) {
    let Ok(raw) = std::fs::read_to_string(path) else { return };
    let cfg = raw.strip_prefix('\u{feff}').unwrap_or(&raw);
    let base_dir = path.parent().unwrap_or_else(|| std::path::Path::new("."));
    for line in cfg.lines() {
        let line = line.trim();
        if line.is_empty() || line.starts_with('#') {
            continue;
        }
        let Some((key, val)) = line.split_once('=') else { continue };
        let key = key.trim();
        let val = val.trim();
        match key {
            "font-size" => {
                let unquoted = unquote_ghostty(val);
                if unquoted.is_empty() {
                    *points = None;
                } else if let Some(p) = parse_ghostty_float(unquoted)
                    && p.is_finite()
                    && p > 0.0
                {
                    *points = Some(p);
                }
            }
            "config-file" => {
                if unquote_ghostty(val).is_empty() {
                    includes.clear();
                } else if let Some(inc) = resolve_ghostty_include(base_dir, val) {
                    includes.push(inc);
                }
            }
            _ => {}
        }
    }
}

/// Ghostty's configured `font-size` (points -> px), following Ghostty's load
/// order: `config`, then `config.ghostty`, then walking a single indexed
/// `config-file` queue where nested includes append to the end, empty
/// `config-file =` clears the queue, duplicate expanded paths are skipped once
/// loaded, and empty `font-size =` resets to default.
fn ghostty_font_size_px(config_dir: &std::path::Path) -> Option<i64> {
    let dir = config_dir.join("ghostty");
    let mut points = None;
    let mut includes = Vec::new();
    for name in ["config", "config.ghostty"] {
        let path = dir.join(name);
        if path.is_file() {
            parse_ghostty_file(&path, &mut points, &mut includes);
        }
    }
    // Deduplicate only files visited through the include queue, using the raw
    // OsString spelling so `/a/./b` stays distinct from `/a/b` as in Ghostty 1.4.
    let mut loaded = std::collections::HashSet::<std::ffi::OsString>::new();
    let mut i = 0;
    let mut budget = 64usize;
    while i < includes.len() && budget > 0 {
        let path = includes[i].clone();
        if path.is_file() && loaded.insert(path.as_os_str().to_os_string()) {
            budget -= 1;
            parse_ghostty_file(&path, &mut points, &mut includes);
        }
        i += 1;
    }
    points.map(|p| (p * 4.0 / 3.0).round().clamp(7.0, 200.0) as i64)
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

/// A theme's colors as Omarchy resolves them: `omarchy-theme-color --all`
/// applies its aliases (legacy color0..color15 names, bg/fg), derived shades
/// and mode (the `mode` key, `theme_type`, a `light.mode` marker, or the
/// background's luminance), so every app on the desktop agrees. Without it,
/// the file's own string keys.
fn resolved_colors(file: &std::path::Path) -> std::collections::HashMap<String, String> {
    let mut out = std::collections::HashMap::new();
    if !file.is_file() {
        return out;
    }
    // Omarchy mixes and judges the mode from #rrggbb only (anything else
    // mixes as black), so it reads a copy in that form, with the light.mode
    // marker beside it if the theme has one.
    let text = std::fs::read_to_string(file).unwrap_or_default();
    let normalized = normalize_hex_values(&text);
    let copy = (normalized != text).then(|| normalized_copy(file, &normalized)).flatten();
    let source = copy.as_ref().map(|d| d.join("colors.toml")).unwrap_or_else(|| file.to_path_buf());
    let resolved = Command::new("omarchy-theme-color").arg("--file").arg(&source).arg("--all").output();
    if let Some(dir) = &copy {
        let _ = std::fs::remove_dir_all(dir);
    }
    if let Ok(res) = resolved
        && res.status.success()
    {
        for line in String::from_utf8_lossy(&res.stdout).lines() {
            if let Some((k, v)) = line.split_once('\t') {
                out.insert(k.trim().to_string(), v.trim().to_string());
            }
        }
        if !out.is_empty() {
            return out;
        }
    }
    if let Ok(table) = normalized.parse::<toml::Table>() {
        for (k, v) in table {
            if let Some(v) = v.as_str() {
                out.insert(k, v.to_string());
            }
        }
    }
    out
}

/// The keys a colors.toml sets itself, before Omarchy fills in the rest.
fn defined_color_keys(file: &std::path::Path) -> std::collections::HashSet<String> {
    std::fs::read_to_string(file)
        .ok()
        .and_then(|s| normalize_hex_values(&s).parse::<toml::Table>().ok())
        .map(|t| t.into_iter().filter(|(_, v)| v.as_str().is_some_and(|s| !s.trim().is_empty())).map(|(k, _)| k).collect())
        .unwrap_or_default()
}

/// Every `#rgb` or `#rrggbbaa` value in a colors.toml as `#rrggbb`.
fn normalize_hex_values(text: &str) -> String {
    let mut out = String::with_capacity(text.len());
    let mut rest = text;
    while let Some(i) = rest.find('#') {
        out.push_str(&rest[..i]);
        let after = &rest[i + 1..];
        let len = after.find(|c: char| !c.is_ascii_alphanumeric()).unwrap_or(after.len());
        let word = &rest[i..i + 1 + len];
        match normalize_hex(word).filter(|_| len == 3 || len == 8) {
            Some(hex) => out.push_str(&hex),
            None => out.push_str(word),
        }
        rest = &after[len..];
    }
    out.push_str(rest);
    out
}

/// A private directory holding `text` as colors.toml, and light.mode when
/// the theme beside `file` has it.
fn normalized_copy(file: &std::path::Path, text: &str) -> Option<PathBuf> {
    use std::os::unix::fs::DirBuilderExt;
    static COPIES: AtomicU64 = AtomicU64::new(0);
    let n = COPIES.fetch_add(1, Ordering::Relaxed);
    let dir = std::env::temp_dir().join(format!("little-arms-theme-{}-{n}", std::process::id()));
    std::fs::DirBuilder::new().mode(0o700).create(&dir).ok()?;
    let marker = file.parent().is_some_and(|p| p.join("light.mode").exists());
    let ok = std::fs::write(dir.join("colors.toml"), text).is_ok()
        && (!marker || std::fs::write(dir.join("light.mode"), "").is_ok());
    if !ok {
        let _ = std::fs::remove_dir_all(&dir);
        return None;
    }
    Some(dir)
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
        if let Some(colors) = Some(resolved_colors(&theme.join("colors.toml"))).filter(|c| follow && !c.is_empty()) {
            obj.insert("omarchy".into(), true.into());
            // An empty or malformed value (a partial theme leaves the ANSI
            // colors blank) counts as missing, so the default stays.
            let get = |k: &str| {
                let v = colors.get(k)?;
                if k == "mode" { Some(v.clone()) } else { normalize_hex(v) }
            };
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
            // Missing colors in a light theme take light-background
            // defaults, so they still read (the built-in ones are for dark).
            let light = obj["mode"].as_str() == Some("light");
            let defaults: Vec<Value> = if light {
                ["#1f2328", "#c4313b", "#2f7d32", "#8a6100", "#2f5fbf", "#8e44ad", "#0f6e7d", "#4a4e55",
                 "#5f646d", "#b02a35", "#276b2a", "#7a5600", "#2a54a8", "#7d3c98", "#0d6170", "#2b2f36"]
                    .iter()
                    .map(|c| Value::from(*c))
                    .collect()
            } else {
                obj["palette"].as_array().cloned().unwrap_or_default()
            };
            let defined = defined_color_keys(&theme.join("colors.toml"));
            // Omarchy's own names for magenta count too.
            let has = |k: &str| {
                defined.contains(k)
                    || (k == "magenta" && defined.contains("purple"))
                    || (k == "bright_magenta" && defined.contains("bright_purple"))
            };
            let palette: Vec<Value> = order
                .iter()
                .enumerate()
                .map(|(i, k)| {
                    // A hue (light or dark theme) the file leaves out, a
                    // bright one along with its base: Omarchy would fill it
                    // from the foreground, so the defaults stand in.
                    const HUES: [&str; 6] = ["red", "green", "yellow", "blue", "magenta", "cyan"];
                    let base = k.strip_prefix("bright_").unwrap_or(k);
                    let defined_at = |name: &str| has(name) || order.iter().position(|o| *o == name).is_some_and(|j| has(&format!("color{j}")));
                    let filled_in = HUES.contains(&base) && !defined_at(k) && !defined_at(base);
                    if filled_in { defaults[i].clone() } else { get(k).map(Value::from).unwrap_or_else(|| defaults[i].clone()) }
                })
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

        if let Ok(out) = Command::new("omarchy-font-current").output() {
            let family = String::from_utf8_lossy(&out.stdout).trim().to_string();
            if !family.is_empty() {
                obj.insert("monoFont".into(), family.into());
            }
        }
    }

    // Match the terminal size the user already picked in Ghostty (points -> px),
    // following XDG_CONFIG_HOME and working outside Omarchy too.
    if let Some(px) = xdg_config_home().and_then(|dir| ghostty_font_size_px(&dir)) {
        obj.insert("monoSize".into(), px.into());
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

/// WCAG contrast between two colors, 1 to 21.
fn contrast(a: &str, b: &str) -> f64 {
    let lin = |c: f64| {
        let c = c / 255.0;
        if c <= 0.03928 { c / 12.92 } else { ((c + 0.055) / 1.055).powf(2.4) }
    };
    let rel = |hex: &str| {
        parse_rgb(hex).map(|(r, g, b)| 0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b)).unwrap_or(0.0)
    };
    let (x, y) = (rel(a), rel(b));
    (x.max(y) + 0.05) / (x.min(y) + 0.05)
}

/// What to draw on a filled color: white, as Rex does, unless the fill is
/// light enough that the theme's darkest color reads better.
fn on_color(fill: &str, chrome: &str, fg: &str) -> String {
    let dark = if luminance(chrome) < luminance(fg) { chrome } else { fg };
    let white = contrast(fill, "#ffffff");
    if white >= 3.0 || white >= contrast(fill, dark) { "#ffffff".into() } else { dark.into() }
}

/// `fg` mixed toward `bg` by `t`, backed off toward `fg` until it reads at
/// `min` contrast against `on`. Rex's ratios hold on dark themes; light
/// themes need the floor.
fn readable_mix(fg: &str, bg: &str, t: f64, on: &str, min: f64) -> String {
    readable_mix_on(fg, bg, t, &[on], min)
}

/// `readable_mix`, readable on every one of `on` (text that appears both
/// inside cards and on the window chrome, like the sidebar's).
fn readable_mix_on(fg: &str, bg: &str, t: f64, on: &[&str], min: f64) -> String {
    let mut t = t;
    loop {
        let c = mix(fg, bg, t);
        if t <= 0.0 || on.iter().all(|o| contrast(&c, o) >= min) {
            return c;
        }
        t = (t - 0.02).max(0.0);
    }
}

/// A color as Rex takes it, `#rrggbb`: `#rgb` is expanded and an alpha
/// (`#rrggbbaa`) dropped, since Rex refuses both forms. None for anything
/// else, which then counts as missing.
fn normalize_hex(v: &str) -> Option<String> {
    let h = v.trim().strip_prefix('#')?;
    if !h.chars().all(|c| c.is_ascii_hexdigit()) {
        return None;
    }
    match h.len() {
        3 => Some(format!("#{}", h.chars().flat_map(|c| [c, c]).collect::<String>().to_ascii_lowercase())),
        6 => Some(format!("#{}", h.to_ascii_lowercase())),
        8 => Some(format!("#{}", h[..6].to_ascii_lowercase())),
        _ => None,
    }
}

/// `color` as small text on every one of `on` at 4.5:1: toward the text
/// color, and past it toward black or white when even the text color
/// misses (a low-contrast theme).
fn state_text(fg: &str, color: &str, on: &[&str]) -> String {
    let reads = |c: &str| on.iter().all(|o| contrast(c, o) >= 4.5);
    let c = readable_mix_on(fg, color, 1.0, on, 4.5);
    if reads(&c) {
        return c;
    }
    // Toward black and toward white: the first that reads everywhere, the
    // nearer of the two if both do, else the end whose worst surface is
    // best.
    let worst = |c: &str| on.iter().map(|o| contrast(c, o)).fold(f64::INFINITY, f64::min);
    let first_reading = |end: &str| {
        (1..=20).map(|i| mix(&c, end, i as f64 / 20.0)).find(|m| reads(m)).map(|m| (contrast(&m, &c), m))
    };
    match (first_reading("#000000"), first_reading("#ffffff")) {
        (Some((da, a)), Some((db, b))) => if da <= db { a } else { b },
        (Some((_, a)), None) => a,
        (None, Some((_, b))) => b,
        (None, None) => if worst("#000000") >= worst("#ffffff") { "#000000".into() } else { "#ffffff".into() },
    }
}

/// Where Activity's state text sits: the popover (container), cards, the
/// sidebar (chrome), and each of those under a row's hover tint (the text
/// color at 6%).
fn state_text_surfaces(card: &str, chrome: &str, fg: &str) -> Vec<String> {
    let container = mix(card, fg, 0.075);
    let mut out = vec![container.clone(), card.to_string(), chrome.to_string()];
    for base in [container, card.to_string(), chrome.to_string()] {
        out.push(mix(&base, fg, 0.06));
    }
    out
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
    let state_on = state_text_surfaces(&card, &chrome, &fg);
    let state_on: Vec<&str> = state_on.iter().map(String::as_str).collect();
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
        // Secondary and tertiary text also sit on the containers inside
        // cards (Settings groups). The floors are the contrast they have in
        // Rex's dark theme, so light themes read as well as Rex does.
        // The sidebar puts them on the chrome too, so they read there as well.
        ("textSecondary", readable_mix_on(&fg, &card, 0.42, &[&mix(&card, &fg, 0.075), &chrome], 5.0)),
        ("textTertiary", readable_mix_on(&fg, &card, 0.6, &[&mix(&card, &fg, 0.075), &chrome], 2.85)),
        // Placeholders sit on input fields, a shade lighter than containers,
        // so they get their own floor against the field.
        ("textPlaceholder", readable_mix(&fg, &card, 0.6, &mix(&card, &fg, 0.175), 3.0)),
        ("onAccent", on_color(&accent, &chrome, &fg)),
        // The accent and red as small text (Activity's states): toward the
        // text color until they read at 4.5:1 on every surface they sit on.
        ("accentText", state_text(&fg, &accent, &state_on)),
    ];
    for (k, v) in surfaces {
        obj.insert(k.into(), v.into());
    }
    // A theme without its own selection color can resolve one that matches
    // the background, which hides every selection. Use a shade of the text.
    let selection = obj.get("selection").and_then(Value::as_str).unwrap_or("").to_string();
    if parse_rgb(&selection).is_none() || contrast(&selection, &card) < 1.25 {
        // Further toward the text until it stands off the background.
        let mut t = 0.22;
        while t < 1.0 && contrast(&mix(&card, &fg, t), &card) < 1.25 {
            t += 0.02;
        }
        obj.insert("selection".into(), mix(&card, &fg, t.min(1.0)).into());
    }
    // A glyph color for each palette tile, the way onAccent is for accent.
    let on_palette: Vec<Value> = obj["palette"]
        .as_array()
        .map(|p| p.iter().map(|c| Value::from(on_color(c.as_str().unwrap_or("#000000"), &chrome, &fg))).collect())
        .unwrap_or_default();
    obj.insert("onPalette".into(), on_palette.into());
    let red = obj["palette"].as_array().and_then(|p| p.get(1)).and_then(Value::as_str).unwrap_or("#ef6b73").to_string();
    obj.insert(
        "dangerText".into(),
        state_text(&fg, &red, &state_on).into(),
    );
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

#[cfg(test)]
mod tests {
    use super::*;

    fn surfaces(card: &str, chrome: &str, fg: &str, accent: &str, palette: &[&str]) -> Map<String, Value> {
        let mut obj = Map::new();
        obj.insert("background".into(), card.into());
        obj.insert("darkBackground".into(), chrome.into());
        obj.insert("foreground".into(), fg.into());
        obj.insert("accent".into(), accent.into());
        obj.insert("palette".into(), palette.iter().map(|c| Value::from(*c)).collect::<Vec<_>>().into());
        derive_surfaces(&mut obj);
        obj
    }

    #[test]
    fn light_theme_text_reads_on_containers() {
        // Flexoki Light.
        let t = surfaces("#FFFCF0", "#F2F0E5", "#100F0F", "#205EA6", &["#AF3029", "#66800B", "#D0A215"]);
        let container = t["container"].as_str().unwrap();
        assert!(contrast(t["textSecondary"].as_str().unwrap(), container) >= 5.0);
        assert!(contrast(t["textTertiary"].as_str().unwrap(), container) >= 2.85);
        let field = mix("#FFFCF0", "#100F0F", 0.175);
        assert!(contrast(t["textPlaceholder"].as_str().unwrap(), &field) >= 3.0);
        // A light yellow tile gets the dark glyph; deep red keeps white.
        let on = t["onPalette"].as_array().unwrap();
        assert_eq!(on[0], "#ffffff");
        assert_eq!(on[2], "#100F0F");
    }

    #[test]
    fn sidebar_text_reads_on_light_chrome() {
        // Catppuccin Latte's legacy shades: chrome much darker than the card.
        // Even the foreground only reaches 3.89:1 there, so secondary text
        // goes all the way to it (it was 3.19:1); tertiary meets its floor.
        let t = surfaces("#eff1f5", "#b3b5b8", "#4c4f69", "#1e66f5", &["#d20f39", "#40a02b", "#df8e1d"]);
        assert_eq!(t["textSecondary"], "#4c4f69");
        assert!(contrast(t["textTertiary"].as_str().unwrap(), "#b3b5b8") >= 2.85);
    }

    #[test]
    fn normalizes_hex_colors() {
        assert_eq!(normalize_hex("#fff").as_deref(), Some("#ffffff"));
        assert_eq!(normalize_hex("#1A1B26").as_deref(), Some("#1a1b26"));
        assert_eq!(normalize_hex("#1a1b26ff").as_deref(), Some("#1a1b26"));
        for bad in ["", "#", "1a1b26", "#12345", "#gggggg", "red"] {
            assert_eq!(normalize_hex(bad), None, "{bad}");
        }
    }

    #[test]
    fn short_colors_resolve_like_long_ones() {
        let text = "background = \"#fff\" # white\naccent = '#2671D980'\nname = \"#tag\"\nx = \"#123456\"\n";
        assert_eq!(
            normalize_hex_values(text),
            "background = \"#ffffff\" # white\naccent = '#2671d9'\nname = \"#tag\"\nx = \"#123456\"\n"
        );
        let dir = std::env::temp_dir().join(format!("la-theme-test-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&dir);
        std::fs::create_dir_all(&dir).unwrap();
        std::fs::write(dir.join("colors.toml"), "background = \"#fff\"\nforeground = \"#111\"\n").unwrap();
        std::fs::write(dir.join("light.mode"), "").unwrap();
        let copy = normalized_copy(&dir.join("colors.toml"), "background = \"#ffffff\"\n").unwrap();
        assert!(copy.join("light.mode").exists());
        assert_eq!(std::fs::read_to_string(copy.join("colors.toml")).unwrap(), "background = \"#ffffff\"\n");
        let colors = resolved_colors(&dir.join("colors.toml"));
        assert_eq!(colors.get("background").map(String::as_str), Some("#ffffff"));
        std::fs::remove_dir_all(&copy).unwrap();
        std::fs::remove_dir_all(&dir).unwrap();
    }

    #[test]
    fn selection_never_matches_the_background() {
        let selection = |bg: &str, fg: &str, sel: &str| {
            let mut obj = Map::new();
            for (k, v) in [("background", bg), ("darkBackground", bg), ("foreground", fg), ("accent", "#2671d9"),
                           ("selection", sel)] {
                obj.insert(k.into(), v.into());
            }
            obj.insert("palette".into(), Vec::<Value>::new().into());
            derive_surfaces(&mut obj);
            obj["selection"].as_str().unwrap().to_string()
        };
        let sel = selection("#ffffff", "#111111", "#ffffff");
        assert!(contrast(&sel, "#ffffff") >= 1.25, "{sel}");
        assert!(contrast(&sel, "#111111") >= 4.5, "{sel}");
        // A dim foreground mixes further, to clear the same floor.
        let sel = selection("#000000", "#757575", "#000000");
        assert!(contrast(&sel, "#000000") >= 1.25, "{sel}");
        // A real selection color stays.
        assert_eq!(selection("#0e1116", "#e7edf3", "#2b3a55"), "#2b3a55");
    }

    #[test]
    fn state_text_reads() {
        let t = surfaces("#0e1116", "#0a0d12", "#e7edf3", "#3262c0", &["#1b1e23", "#ef6b73"]);
        for k in ["accentText", "dangerText"] {
            let c = t[k].as_str().unwrap();
            for on in state_text_surfaces("#0e1116", "#0a0d12", "#e7edf3") {
                let on = on.as_str();
                assert!(contrast(c, on) >= 4.5, "{k} {c} on {on}");
            }
        }
    }

    #[test]
    fn state_text_reads_on_low_contrast_light_theme() {
        let t = surfaces("#f0f0f0", "#f0f0f0", "#666666", "#3262c0", &["#1b1e23", "#ef6b73"]);
        for k in ["accentText", "dangerText"] {
            let c = t[k].as_str().unwrap();
            for on in state_text_surfaces("#f0f0f0", "#f0f0f0", "#666666") {
                assert!(contrast(c, &on) >= 4.5, "{k} {c} on {on}");
            }
        }
    }

    #[test]
    fn state_text_picks_the_end_that_reads() {
        // Mid-grey cards and chrome with darker text: white misses on the
        // chrome, black clears everywhere.
        let t = surfaces("#7f7f7f", "#7b7b7b", "#626262", "#3262c0", &["#1b1e23", "#ef6b73"]);
        let c = t["dangerText"].as_str().unwrap();
        for on in state_text_surfaces("#7f7f7f", "#7b7b7b", "#626262") {
            assert!(contrast(c, &on) >= 4.5, "{c} on {on}");
        }
    }

    #[test]
    fn light_defaults_read_on_light_backgrounds() {
        for c in ["#c4313b", "#2f7d32", "#8a6100", "#2f5fbf", "#8e44ad", "#0f6e7d"] {
            assert!(contrast(c, "#f6f1e9") >= 4.5, "{c}");
        }
    }

    #[test]
    fn dark_theme_keeps_rex_ratios() {
        let t = surfaces("#0e1116", "#0a0d12", "#e7edf3", "#3262c0", &[]);
        assert_eq!(t["textSecondary"], mix("#e7edf3", "#0e1116", 0.42));
        assert_eq!(t["textTertiary"], mix("#e7edf3", "#0e1116", 0.6));
        assert_eq!(t["onAccent"], "#ffffff");
    }

    #[test]
    fn reads_ghostty_font_size_from_config_dir() {
        let dir = std::env::temp_dir().join(format!("la-ghostty-font-test-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&dir);
        std::fs::create_dir_all(dir.join("ghostty")).unwrap();
        assert_eq!(ghostty_font_size_px(&dir), None);
        std::fs::write(
            dir.join("ghostty/config"),
            "# font-size = 99\nfont-size = 12\nfont-size = -5\nfont-size = 30\n",
        )
        .unwrap();
        assert_eq!(ghostty_font_size_px(&dir), Some(40));
        // Empty `font-size =` resets to unset/default.
        std::fs::write(dir.join("ghostty/config"), "font-size = 21\nfont-size =\n").unwrap();
        assert_eq!(ghostty_font_size_px(&dir), None);
        // Includes run after the declaring files; optional `?` and quotes work.
        std::fs::write(dir.join("ghostty/inc.conf"), "font-size = 29\n").unwrap();
        std::fs::write(dir.join("ghostty/config"), "config-file = \"?inc.conf\"\nfont-size = 15\n").unwrap();
        assert_eq!(ghostty_font_size_px(&dir), Some(39));
        // `config.ghostty` runs before queued `config-file` includes from `config`.
        std::fs::write(dir.join("ghostty/config.ghostty"), "font-size = 18\n").unwrap();
        assert_eq!(ghostty_font_size_px(&dir), Some(39));
        // Empty `config-file =` clears earlier queued includes.
        std::fs::write(dir.join("ghostty/config.ghostty"), "config-file =\nfont-size = 15\n").unwrap();
        assert_eq!(ghostty_font_size_px(&dir), Some(20));
        // Self-including cycles terminate cleanly.
        std::fs::write(dir.join("ghostty/config"), "font-size = 18\nconfig-file = config\n").unwrap();
        std::fs::remove_file(dir.join("ghostty/config.ghostty")).unwrap();
        assert_eq!(ghostty_font_size_px(&dir), Some(24));
        // Nested includes follow a single indexed BFS queue (a -> c runs after b).
        std::fs::write(dir.join("ghostty/c"), "font-size = 30\n").unwrap();
        std::fs::write(dir.join("ghostty/b"), "font-size = 20\n").unwrap();
        std::fs::write(dir.join("ghostty/a"), "font-size = 15\nconfig-file = c\n").unwrap();
        std::fs::write(dir.join("ghostty/config"), "config-file = a\nconfig-file = b\n").unwrap();
        assert_eq!(ghostty_font_size_px(&dir), Some(40));
        // Empty `config-file =` inside `a` clears pending sibling `b`.
        std::fs::write(dir.join("ghostty/a"), "font-size = 15\nconfig-file =\n").unwrap();
        assert_eq!(ghostty_font_size_px(&dir), Some(20));
        // Duplicate includes are skipped once loaded (a, b, a -> b's 20 pt wins).
        std::fs::write(dir.join("ghostty/a"), "font-size = 15\n").unwrap();
        std::fs::write(dir.join("ghostty/config"), "config-file = a\nconfig-file = b\nconfig-file = a\n").unwrap();
        assert_eq!(ghostty_font_size_px(&dir), Some(27));
        // Optional `?` before outer quotes (`?"file with spaces"`).
        std::fs::write(dir.join("ghostty/file with spaces"), "font-size = 25\n").unwrap();
        std::fs::write(dir.join("ghostty/config"), "config-file = ?\"file with spaces\"\n").unwrap();
        assert_eq!(ghostty_font_size_px(&dir), Some(33));
        // Relative symlink include resolves nested relative includes from its target dir.
        std::fs::create_dir_all(dir.join("ghostty/configs")).unwrap();
        std::fs::write(dir.join("ghostty/configs/font"), "font-size = 30\n").unwrap();
        std::fs::write(dir.join("ghostty/configs/actual"), "font-size = 15\nconfig-file = font\n").unwrap();
        std::os::unix::fs::symlink("configs/actual", dir.join("ghostty/linked")).unwrap();
        std::fs::write(dir.join("ghostty/config"), "config-file = linked\n").unwrap();
        assert_eq!(ghostty_font_size_px(&dir), Some(40));
        // Absolute symlink alias keeps its path spelling for dedup, so a, b, abs(alias_a) ends at a's 15 pt.
        std::os::unix::fs::symlink(dir.join("ghostty/a"), dir.join("ghostty/alias_a")).unwrap();
        let abs_alias = dir.join("ghostty/alias_a");
        std::fs::write(
            dir.join("ghostty/config"),
            format!("config-file = a\nconfig-file = b\nconfig-file = {}\n", abs_alias.display()),
        )
        .unwrap();
        assert_eq!(ghostty_font_size_px(&dir), Some(20));
        // Leading UTF-8 BOM doesn't hide the first directive.
        std::fs::write(dir.join("ghostty/config"), "\u{feff}font-size = 30\n").unwrap();
        assert_eq!(ghostty_font_size_px(&dir), Some(40));
        // Absolute path with `/./` keeps its own dedup key (a 15pt, b 21pt, /..././a 15pt -> 15pt).
        std::fs::write(dir.join("ghostty/b"), "font-size = 21\n").unwrap();
        std::fs::write(
            dir.join("ghostty/config"),
            format!(
                "config-file = {0}/a\nconfig-file = {0}/b\nconfig-file = {0}/./a\n",
                dir.join("ghostty").display()
            ),
        )
        .unwrap();
        assert_eq!(ghostty_font_size_px(&dir), Some(20));
        // Explicitly including the top-level `config` after `b` re-applies `config` once.
        std::fs::write(
            dir.join("ghostty/config"),
            "font-size = 15\nconfig-file = b\nconfig-file = config\n",
        )
        .unwrap();
        assert_eq!(ghostty_font_size_px(&dir), Some(20));
        // Quoted filenames preserve leading/trailing whitespace and literal backslashes.
        std::fs::write(dir.join("ghostty/ file "), "font-size = 24\n").unwrap();
        std::fs::write(dir.join("ghostty/file"), "font-size = 16\n").unwrap();
        std::fs::write(dir.join("ghostty/config"), "config-file = \" file \"\n").unwrap();
        assert_eq!(ghostty_font_size_px(&dir), Some(32));
        std::fs::write(dir.join("ghostty/config"), "config-file = ?\" file \"\n").unwrap();
        assert_eq!(ghostty_font_size_px(&dir), Some(32));
        std::fs::write(dir.join("ghostty/config"), "config-file = \"? file \"\n").unwrap();
        assert_eq!(ghostty_font_size_px(&dir), Some(32));
        std::fs::write(dir.join("ghostty/a\\b"), "font-size = 24\n").unwrap();
        std::fs::write(dir.join("ghostty/ab"), "font-size = 42\n").unwrap();
        std::fs::write(dir.join("ghostty/config"), "config-file = \"a\\b\"\n").unwrap();
        assert_eq!(ghostty_font_size_px(&dir), Some(32));
        // Empty quoted `config-file = ""` clears earlier includes; `font-size = ""` resets to default;
        // `config-file = ?""` and `"?"` do not clear earlier includes.
        std::fs::write(dir.join("ghostty/base"), "font-size = 30\n").unwrap();
        std::fs::write(
            dir.join("ghostty/config"),
            "font-size = 16\nconfig-file = base\nconfig-file = \"\"\n",
        )
        .unwrap();
        assert_eq!(ghostty_font_size_px(&dir), Some(21));
        std::fs::write(
            dir.join("ghostty/config"),
            "font-size = 16\nconfig-file = base\nconfig-file = ?\"\"\n",
        )
        .unwrap();
        assert_eq!(ghostty_font_size_px(&dir), Some(40));
        std::fs::write(dir.join("ghostty/config"), "font-size = 30\nfont-size = \"\"\n").unwrap();
        assert_eq!(ghostty_font_size_px(&dir), None);
        // Hexadecimal and underscore-separated Ghostty font sizes (Zig parseFloat).
        std::fs::write(dir.join("ghostty/config"), "font-size = 22\nfont-size = 0x10\n").unwrap();
        assert_eq!(ghostty_font_size_px(&dir), Some(21));
        std::fs::write(dir.join("ghostty/config"), "font-size = 0x10.8p0\n").unwrap();
        assert_eq!(ghostty_font_size_px(&dir), Some(22));
        std::fs::write(dir.join("ghostty/config"), "font-size = 0x10p1\n").unwrap();
        assert_eq!(ghostty_font_size_px(&dir), Some(43));
        std::fs::write(dir.join("ghostty/config"), "font-size = 1_6\n").unwrap();
        assert_eq!(ghostty_font_size_px(&dir), Some(21));
        // Huge hex mantissa offset by negative exponent does not overflow before scaling.
        let huge_hex = format!("font-size = 13\nfont-size = 0x1{}p-1020\n", "0".repeat(256));
        std::fs::write(dir.join("ghostty/config"), huge_hex).unwrap();
        assert_eq!(ghostty_font_size_px(&dir), Some(21));
        let tiny_frac = format!("font-size = 0x0.{}1p1032\n", "0".repeat(256));
        std::fs::write(dir.join("ghostty/config"), tiny_frac).unwrap();
        assert_eq!(ghostty_font_size_px(&dir), Some(21));
        std::fs::write(dir.join("ghostty/config"), "font-size = \" 20 \"\n").unwrap();
        assert_eq!(ghostty_font_size_px(&dir), None);
        // Double signs are invalid and keep the previous valid font size.
        for bad in ["--16", "++16", "+-16", "-+16", "--0x10", "++0x10"] {
            std::fs::write(dir.join("ghostty/config"), format!("font-size = 30\nfont-size = {bad}\n")).unwrap();
            assert_eq!(ghostty_font_size_px(&dir), Some(40), "bad font-size {bad:?} should be ignored");
        }
        // `~//...` preserves `$HOME` instead of letting PathBuf::join treat `/...` as absolute,
        // and missing/empty `HOME` returns None without panicking.
        let fake_home = std::ffi::OsStr::new("/tmp/little-arms-home");
        assert_eq!(
            resolve_ghostty_include_with_home(&dir, "~//configs/a", Some(fake_home)),
            Some(PathBuf::from("/tmp/little-arms-home//configs/a"))
        );
        assert_eq!(resolve_ghostty_include_with_home(&dir, "~//configs/a", None), None);
        assert_eq!(resolve_ghostty_include_with_home(&dir, "~/configs/a", Some(std::ffi::OsStr::new(""))), None);
        std::fs::remove_dir_all(&dir).unwrap();
    }
}
