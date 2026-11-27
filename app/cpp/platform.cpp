#include "platform.h"

#include <QGuiApplication>
#include <QIcon>
#include <QString>

void la_set_desktop_file_name(rust::Str name)
{
    // On Wayland this becomes the xdg app-id, which Hyprland rules match on.
    QGuiApplication::setDesktopFileName(QString::fromUtf8(name.data(), static_cast<qsizetype>(name.size())));
}

void la_set_window_icon(rust::Str theme_name, rust::Str fallback_qrc)
{
    const QString theme = QString::fromUtf8(theme_name.data(), static_cast<qsizetype>(theme_name.size()));
    const QString fallback = QString::fromUtf8(fallback_qrc.data(), static_cast<qsizetype>(fallback_qrc.size()));
    QGuiApplication::setWindowIcon(QIcon::fromTheme(theme, QIcon(fallback)));
}
