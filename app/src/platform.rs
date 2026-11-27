#[cxx_qt::bridge]
pub mod ffi {
    unsafe extern "C++" {
        include!("platform.h");
        fn la_set_desktop_file_name(name: &str);
        fn la_set_window_icon(theme_name: &str, fallback_qrc: &str);
    }
}

pub use ffi::la_set_desktop_file_name as set_desktop_file_name;
pub use ffi::la_set_window_icon as set_window_icon;
