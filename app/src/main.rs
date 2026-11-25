mod platform;

use cxx_qt_lib::{QGuiApplication, QQmlApplicationEngine, QString, QUrl};

fn main() {
    // Hyprland draws no decorations, and we draw our own chrome everywhere else.
    // SAFETY: set before Qt or any other thread starts.
    unsafe { std::env::set_var("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1") };

    let mut app = QGuiApplication::new();
    if let Some(app) = app.as_mut() {
        app.set_application_name(&QString::from("little-arms"));
    }

    platform::set_desktop_file_name("little-arms");

    let mut engine = QQmlApplicationEngine::new();
    if let Some(engine) = engine.as_mut() {
        engine.load(&QUrl::from("qrc:/qt/qml/LittleArms/qml/Main.qml"));
    }

    if let Some(app) = app.as_mut() {
        app.exec();
    }
}
