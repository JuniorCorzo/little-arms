use cxx_qt_build::{CppFile, CxxQtBuilder, MocArguments, QmlFile, QmlModule};

const QML: &[&str] = &[
    "qml/Main.qml",
    "qml/Sidebar.qml",
    "qml/TopBar.qml",
    "qml/SessionPicker.qml",
    "qml/PaneArea.qml",
    "qml/PaneCard.qml",
    "qml/CommandPalette.qml",
    "qml/ContextMenu.qml",
    "qml/LeaderHint.qml",
    "qml/Icon.qml",
    "qml/IconButton.qml",
    "qml/ProgramIcon.qml",
    "qml/HostSheet.qml",
    "qml/settings/ServerPage.qml",
    "qml/settings/RemoteHostsPage.qml",
];

// Shared design tokens and settings, as QML singletons.
const SINGLETONS: &[&str] = &["qml/Style.qml", "qml/Prefs.qml", "qml/Remote.qml"];

// Plain JS libraries ride along as resources at the module's path.
const JS: &[&str] = &["qml/Actions.js", "qml/Icons.js"];

fn main() {
    println!("cargo::rustc-link-lib=ghostty-vt");
    for f in QML.iter().chain(SINGLETONS).chain(JS) {
        println!("cargo::rerun-if-changed={f}");
    }
    let module = QmlModule::new("LittleArms")
        .qml_files(QML.iter().copied())
        .qml_files(SINGLETONS.iter().map(|f| QmlFile::from(*f).singleton(true)));
    CxxQtBuilder::new_qml_module(module)
        .qt_module("Quick")
        .qrc_resources(JS.iter().copied())
        .files(["src/platform.rs", "src/terminal_ffi.rs", "src/theme.rs", "src/workspace.rs"])
        .cpp_files(["cpp/platform.cpp", "cpp/terminal_core.cpp", "cpp/terminal_item.cpp"])
        .cpp_file(CppFile::from("cpp/terminal_item.h").moc_arguments(MocArguments::default().uri("LittleArms")))
        .include_dir("cpp")
        .build();
}
