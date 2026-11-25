#include "platform.h"

#include <QGuiApplication>
#include <QString>

void la_set_desktop_file_name(rust::Str name)
{
    // On Wayland this becomes the xdg app-id, which Hyprland rules match on.
    QGuiApplication::setDesktopFileName(QString::fromUtf8(name.data(), static_cast<qsizetype>(name.size())));
}
