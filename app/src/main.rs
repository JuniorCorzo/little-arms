mod integrations;
mod platform;
mod terminal_ffi;
mod theme;
mod workspace;

use cxx_qt_lib::{QGuiApplication, QQmlApplicationEngine, QString, QUrl};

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
