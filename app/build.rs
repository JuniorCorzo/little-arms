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
    "qml/FadeText.qml",
    "qml/Icon.qml",
    "qml/IconButton.qml",
    "qml/ProgramIcon.qml",
    "qml/StatusDot.qml",
    "qml/ActivityList.qml",
    "qml/ActivityPopover.qml",
    // Settings: the overlay, its controls and the custom pages. Generic
    // pages come from SettingsSchema.js; ServerPage.qml and
    // RemoteHostsPage.qml slot in by name when they exist.
    "qml/settings/SettingsWindow.qml",
    "qml/settings/SettingsPage.qml",
    "qml/settings/SettingRow.qml",
    "qml/settings/SettingGroup.qml",
    "qml/settings/SettingSwitch.qml",
    "qml/settings/SettingSegmented.qml",
    "qml/settings/SettingMenu.qml",
    "qml/settings/SettingSlider.qml",
    "qml/settings/SettingButton.qml",
    "qml/settings/IntegrationsPage.qml",
    "qml/settings/ShortcutsPage.qml",
    "qml/HostSheet.qml",
    "qml/settings/ServerPage.qml",
    "qml/settings/RemoteHostsPage.qml",
];

// Shared design tokens and settings, as QML singletons.
const SINGLETONS: &[&str] = &["qml/Style.qml", "qml/Prefs.qml", "qml/Remote.qml"];

// Plain JS libraries ride along as resources at the module's path.
const JS: &[&str] = &["qml/Actions.js", "qml/Icons.js", "qml/Programs.js", "qml/Glyphs.js", "qml/Activity.js", "qml/SettingsSchema.js"];

fn main() {
    println!("cargo::rustc-link-lib=ghostty-vt");
    for f in QML.iter().chain(SINGLETONS).chain(JS) {
        println!("cargo::rerun-if-changed={f}");
    }
    // Rex's program glyphs that keep their own colors (scripts/import-rex-glyphs.py).
    println!("cargo::rerun-if-changed=resources/glyphs");
    let mut glyphs: Vec<String> = std::fs::read_dir("resources/glyphs")
        .map(|dir| dir.filter_map(|e| e.ok()).map(|e| format!("resources/glyphs/{}", e.file_name().to_string_lossy())).collect())
        .unwrap_or_default();
    glyphs.retain(|f| f.ends_with(".svg"));
    glyphs.sort();
    let module = QmlModule::new("LittleArms")
        .qml_files(QML.iter().copied())
        .qml_files(SINGLETONS.iter().map(|f| QmlFile::from(*f).singleton(true)));
    CxxQtBuilder::new_qml_module(module)
        .qt_module("Quick")
        .qrc_resources(JS.iter().copied())
        .qrc_resources(glyphs.iter().map(String::as_str))
        .files(["src/integrations.rs", "src/platform.rs", "src/terminal_ffi.rs", "src/theme.rs", "src/workspace.rs"])
        .cpp_files(["cpp/notifier.cpp", "cpp/platform.cpp", "cpp/terminal_core.cpp", "cpp/terminal_item.cpp"])
        .cpp_file(CppFile::from("cpp/notifier.h").moc_arguments(MocArguments::default().uri("LittleArms")))
        .cpp_file(CppFile::from("cpp/terminal_item.h").moc_arguments(MocArguments::default().uri("LittleArms")))
        .include_dir("cpp")
        .build();
}
