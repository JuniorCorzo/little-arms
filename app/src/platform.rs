#[cxx_qt::bridge]
pub mod ffi {
    unsafe extern "C++" {
        include!("platform.h");
        fn la_set_desktop_file_name(name: &str);
    }
}

pub use ffi::la_set_desktop_file_name as set_desktop_file_name;
