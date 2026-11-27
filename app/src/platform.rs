#[cxx_qt::bridge]
pub mod ffi {
    unsafe extern "C++" {
        include!("cxx-qt-lib/qbytearray.h");
        include!("cxx-qt-lib/qguiapplication.h");
        include!("cxx-qt-lib/qvector.h");
        include!("platform.h");

        type QByteArray = cxx_qt_lib::QByteArray;
        type QGuiApplication = cxx_qt_lib::QGuiApplication;
        type QVector_QByteArray = cxx_qt_lib::QVector<QByteArray>;

        fn la_new_gui_application(args: &QVector_QByteArray) -> UniquePtr<QGuiApplication>;
        fn la_set_desktop_file_name(name: &str);
        fn la_set_window_icon(theme_name: &str, fallback_qrc: &str);
    }
}

pub use ffi::la_new_gui_application as new_gui_application;
pub use ffi::la_set_desktop_file_name as set_desktop_file_name;
pub use ffi::la_set_window_icon as set_window_icon;
