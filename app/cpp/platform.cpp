#include "platform.h"

#include <QGuiApplication>
#include <QIcon>
#include <QObject>
#include <QString>
#include <QSurfaceFormat>

#include <vector>

namespace {
// QGuiApplication stores references to argc and argv for its entire lifetime,
// so keep the owned byte buffers parented to the application object.
struct ArgvHolder : QObject {
    QVector<QByteArray> storage;
    std::vector<char *> ptrs;
    int argc = 0;

    explicit ArgvHolder(const QVector<QByteArray> &args) : storage(args)
    {
        ptrs.reserve(static_cast<size_t>(storage.size()) + 1);
        for (QByteArray &arg : storage)
            ptrs.push_back(arg.data());
        ptrs.push_back(nullptr);
        argc = static_cast<int>(storage.size());
    }
};
} // namespace

std::unique_ptr<QGuiApplication> la_new_gui_application(const QVector<QByteArray> &args)
{
    // Ask EGL/Wayland for 8 bits per color channel; with the default -1
    // (unspecified), eglChooseConfig sorts smaller buffers first and picks
    // 16-bit RGB565, which posterizes dark shadows into hard bands.
    QSurfaceFormat fmt = QSurfaceFormat::defaultFormat();
    fmt.setRedBufferSize(8);
    fmt.setGreenBufferSize(8);
    fmt.setBlueBufferSize(8);
    fmt.setAlphaBufferSize(8);
    QSurfaceFormat::setDefaultFormat(fmt);

    auto *holder = new ArgvHolder(args);
    auto app = std::make_unique<QGuiApplication>(holder->argc, holder->ptrs.data());
    holder->setParent(app.get());
    return app;
}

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
