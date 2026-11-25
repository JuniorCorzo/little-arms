use cxx_qt_build::{CppFile, CxxQtBuilder, MocArguments, QmlModule};

const QML: &[&str] = &[
    "qml/Main.qml",
    "qml/Toolbar.qml",
    "qml/TabPill.qml",
    "qml/PaneArea.qml",
    "qml/PaneCard.qml",
    "qml/CommandPalette.qml",
    "qml/LeaderHint.qml",
    "qml/Icon.qml",
    "qml/IconButton.qml",
    "qml/ProgramIcon.qml",
];

// Plain JS libraries ride along as resources at the module's path.
const JS: &[&str] = &["qml/Actions.js", "qml/Icons.js"];

fn main() {
    println!("cargo::rustc-link-lib=ghostty-vt");
    for f in QML.iter().chain(JS) {
        println!("cargo::rerun-if-changed={f}");
    }
    CxxQtBuilder::new_qml_module(QmlModule::new("LittleArms").qml_files(QML.iter().copied()))
        .qt_module("Quick")
        .qrc_resources(JS.iter().copied())
        .files(["src/platform.rs", "src/terminal_ffi.rs", "src/theme.rs", "src/workspace.rs"])
        .cpp_files(["cpp/platform.cpp", "cpp/terminal_core.cpp", "cpp/terminal_item.cpp"])
        .cpp_file(CppFile::from("cpp/terminal_item.h").moc_arguments(MocArguments::default().uri("LittleArms")))
        .include_dir("cpp")
        .build();
}
