mod integrations;
mod platform;
mod terminal_ffi;
mod theme;
mod workspace;

use cxx_qt_lib::{QGuiApplication, QQmlApplicationEngine, QString, QUrl};

fn parse_exec_args(args: impl IntoIterator<Item = String>) -> Option<Vec<String>> {
    let mut iter = args.into_iter();
    while let Some(arg) = iter.next() {
        if arg == "-e" {
            let cmd: Vec<String> = iter.collect();
            return (!cmd.is_empty()).then_some(cmd);
        }
    }
    None
}

fn main() {
    // Hyprland draws no decorations, and we draw our own chrome everywhere else.
    // SAFETY: set before Qt or any other thread starts.
    unsafe {
        std::env::set_var("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1");
        // QML errors belong on stderr, not only in the journal.
        if std::env::var_os("QT_FORCE_STDERR_LOGGING").is_none() {
            std::env::set_var("QT_FORCE_STDERR_LOGGING", "1");
        }
    }

    if let Some(argv) = parse_exec_args(std::env::args_os().skip(1).map(|s| s.to_string_lossy().into_owned())) {
        let cwd = std::env::current_dir().ok().and_then(|p| p.into_os_string().into_string().ok());
        workspace::set_launch_command(argv, cwd);
    }

    let mut app = QGuiApplication::new();
    if let Some(mut app) = app.as_mut() {
        app.as_mut().set_application_name(&QString::from("little-arms"));
        app.as_mut().set_application_version(&QString::from(env!("CARGO_PKG_VERSION")));
    }

    platform::set_desktop_file_name("little-arms");
    platform::set_window_icon("little-arms", ":/qt/qml/packaging/icons/little-arms.svg");

    let mut engine = QQmlApplicationEngine::new();
    if let Some(engine) = engine.as_mut() {
        engine.load(&QUrl::from("qrc:/qt/qml/LittleArms/qml/Main.qml"));
    }

    let code = app.as_mut().map(|app| app.exec()).unwrap_or(0);

    // The network thread feeds terminals and the notifier; stop it while
    // they're still alive. The engine and app drop after this.
    workspace::shutdown(std::time::Duration::from_secs(1));
    drop(engine);
    drop(app);
    // Qt.exit(code) from QML (a failed --screenshot) reaches the shell.
    if code != 0 {
        std::process::exit(code);
    }
}

#[cfg(test)]
mod tests {
    use super::parse_exec_args;

    #[test]
    fn parses_exec_args_after_dash_e() {
        let v = |s: &[&str]| s.iter().map(|x| (*x).to_string()).collect::<Vec<_>>();
        assert_eq!(parse_exec_args(v(&[])), None);
        assert_eq!(parse_exec_args(v(&["--screenshot=/tmp/x.png"])), None);
        assert_eq!(parse_exec_args(v(&["-e"])), None);
        assert_eq!(
            parse_exec_args(v(&["-e", "/usr/bin/touch", "/tmp/a b"])),
            Some(v(&["/usr/bin/touch", "/tmp/a b"]))
        );
        assert_eq!(
            parse_exec_args(v(&["--screenshot=/tmp/x.png", "-e", "sh", "-c", "echo -e --screenshot=/tmp/y.png"])),
            Some(v(&["sh", "-c", "echo -e --screenshot=/tmp/y.png"]))
        );
    }
}
