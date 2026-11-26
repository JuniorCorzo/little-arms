//! Rust → C++ hand-off for terminal bytes. The data stream tasks call these
//! from tokio threads; `TerminalCore` (C++) does its own locking. Feeds and
//! ends carry their stream's nonce, so a stream that was replaced can't
//! write into its successor's screen.

#[cxx_qt::bridge]
pub mod ffi {
    unsafe extern "C++" {
        include!("terminal_core.h");
        fn la_terminal_begin(block_id: &str, nonce: u64);
        fn la_terminal_feed(block_id: &str, nonce: u64, bytes: &[u8]);
        fn la_terminal_ended(block_id: &str, nonce: u64);
        fn la_terminal_release(block_id: &str);
    }
}

pub use ffi::{
    la_terminal_begin as begin, la_terminal_ended as ended, la_terminal_feed as feed, la_terminal_release as release,
};
