use cxx_qt_build::{CxxQtBuilder, QmlModule};

fn main() {
    CxxQtBuilder::new_qml_module(QmlModule::new("LittleArms").qml_files(["qml/Main.qml"]))
        .qt_module("Quick")
        .file("src/platform.rs")
        .cpp_file("cpp/platform.cpp")
        .include_dir("cpp")
        .build();
}
