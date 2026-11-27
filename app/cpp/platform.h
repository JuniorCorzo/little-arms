#pragma once

#include <memory>

#include <QByteArray>
#include <QGuiApplication>
#include <QVector>

#include "rust/cxx.h"

// Process-level setup that has no Rust binding in cxx-qt-lib.
std::unique_ptr<QGuiApplication> la_new_gui_application(const QVector<QByteArray> &args);
void la_set_desktop_file_name(rust::Str name);
void la_set_window_icon(rust::Str theme_name, rust::Str fallback_qrc);
