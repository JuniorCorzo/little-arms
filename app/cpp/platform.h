#pragma once

#include "rust/cxx.h"

// Process-level setup that has no Rust binding in cxx-qt-lib.
void la_set_desktop_file_name(rust::Str name);
void la_set_window_icon(rust::Str theme_name, rust::Str fallback_qrc);
