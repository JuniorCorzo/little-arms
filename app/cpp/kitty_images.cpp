#include "kitty_images.h"

#include <QBuffer>
#include <QImageReader>
#include <QQuickWindow>
#include <QSGImageNode>
#include <QSGNode>
#include <QSGTexture>

#include <algorithm>
#include <cstring>
#include <limits>
#include <mutex>

namespace {

// The most libghostty-vt keeps of one Kitty image: 400 MiB of decoded
// pixels and 10000 pixels a side (max_size and max_dimension in its
// graphics_image.zig, both taken from Kitty).
constexpr qint64 kMaxImageBytes = 400ll * 1024 * 1024;
constexpr int kMaxImageSide = 10000;

// Qt's image allocation limit is process-wide. A decode that needs more
// than it allows raises it and puts it back after, holding this all the
// while, so every other decode reads the limit as it was.
std::mutex g_allocationLimitMutex;

// Kitty graphics PNGs (f=100). The library needs the host to decode them;
// without this it drops every PNG a program sends. QImage writes the RGBA
// the library asks for into a buffer from its allocator, which then owns it.
//
// The image's size comes from its header first: one past the library's
// limits is refused before any pixels are decoded. One within them is
// decoded under an allocation limit just big enough for it, since Qt's
// default of 256 MiB would refuse images the terminal allows.
bool decodePng(void *, const GhosttyAllocator *allocator, const uint8_t *data, size_t len, GhosttySysImage *out)
{
    if (!data || !out || len == 0 || len > size_t(std::numeric_limits<qsizetype>::max()))
        return false;
    QByteArray bytes = QByteArray::fromRawData(reinterpret_cast<const char *>(data), qsizetype(len));
    QBuffer buffer(&bytes);
    if (!buffer.open(QIODevice::ReadOnly))
        return false;
    QImageReader reader(&buffer, "PNG");
    const QSize header = reader.size();
    if (!header.isValid() || header.width() > kMaxImageSide || header.height() > kMaxImageSide
        || qint64(header.width()) * header.height() * 4 > kMaxImageBytes)
        return false;
    // What Qt allocates to decode it, in the format it decodes to: 16-bit
    // PNGs take 8 bytes a pixel before they're converted to RGBA.
    const int depth = std::max(32, int(QImage::toPixelFormat(reader.imageFormat()).bitsPerPixel()));
    const qint64 needMb = qint64(header.width()) * header.height() * (depth / 8) / (1024 * 1024) + 1;
    QImage image;
    {
        std::unique_lock lock(g_allocationLimitMutex);
        const int limit = QImageReader::allocationLimit();
        const bool raise = limit > 0 && limit < needMb;
        if (raise)
            QImageReader::setAllocationLimit(int(needMb));
        else
            lock.unlock();
        const bool read = reader.read(&image);
        if (raise)
            QImageReader::setAllocationLimit(limit);
        if (!read)
            return false;
    }
    if (image.size() != header)
        return false;
    image.convertTo(QImage::Format_RGBA8888);
    if (image.isNull())
        return false;
    const size_t width = size_t(image.width()), height = size_t(image.height()), stride = width * 4;
    const size_t size = stride * height;
    uint8_t *pixels = ghostty_alloc(allocator, size);
    if (!pixels)
        return false;
    for (size_t y = 0; y < height; ++y)
        std::memcpy(pixels + y * stride, image.constScanLine(int(y)), stride);
    out->width = uint32_t(width);
    out->height = uint32_t(height);
    out->data = pixels;
    out->data_len = size;
    return true;
}

// The library's system hooks are process-wide and must be set before any
// thread uses it, so set this one during static initialization.
const bool g_pngDecoder = [] {
    return ghostty_sys_set(GHOSTTY_SYS_OPT_DECODE_PNG, reinterpret_cast<const void *>(&decodePng))
        == GHOSTTY_SUCCESS;
}();

// A copy of an image's pixels, in a QImage format that holds them as they
// are (gray with alpha has none, so it becomes RGBA). Null if the pixels
// haven't all arrived or don't add up to the image's size.
QImage copyPixels(GhosttyKittyGraphicsImage image)
{
    if (!image)
        return {};
    uint32_t width = 0, height = 0;
    GhosttyKittyImageFormat format = GHOSTTY_KITTY_IMAGE_FORMAT_RGBA;
    GhosttyString pixels{};
    const GhosttyKittyGraphicsImageData keys[] = {
        GHOSTTY_KITTY_GRAPHICS_IMAGE_DATA_WIDTH,
        GHOSTTY_KITTY_GRAPHICS_IMAGE_DATA_HEIGHT,
        GHOSTTY_KITTY_GRAPHICS_IMAGE_DATA_FORMAT,
        GHOSTTY_KITTY_GRAPHICS_IMAGE_DATA_PIXELS,
    };
    void *values[] = {&width, &height, &format, &pixels};
    if (ghostty_kitty_graphics_image_get_multi(image, 4, keys, values, nullptr) != GHOSTTY_SUCCESS)
        return {};
    if (width == 0 || height == 0 || width > 32768 || height > 32768 || !pixels.ptr)
        return {};

    size_t bpp = 0;
    QImage::Format qformat = QImage::Format_Invalid;
    switch (format) {
    case GHOSTTY_KITTY_IMAGE_FORMAT_RGB: bpp = 3; qformat = QImage::Format_RGB888; break;
    case GHOSTTY_KITTY_IMAGE_FORMAT_RGBA: bpp = 4; qformat = QImage::Format_RGBA8888; break;
    case GHOSTTY_KITTY_IMAGE_FORMAT_GRAY: bpp = 1; qformat = QImage::Format_Grayscale8; break;
    case GHOSTTY_KITTY_IMAGE_FORMAT_GRAY_ALPHA: bpp = 2; qformat = QImage::Format_RGBA8888; break;
    default: return {};
    }
    const size_t stride = size_t(width) * bpp;
    if (pixels.len != stride * height)
        return {};
    QImage out(int(width), int(height), qformat);
    if (out.isNull())
        return {};
    for (uint32_t y = 0; y < height; ++y) {
        const uint8_t *src = pixels.ptr + size_t(y) * stride;
        uchar *dst = out.scanLine(int(y));
        if (format == GHOSTTY_KITTY_IMAGE_FORMAT_GRAY_ALPHA) {
            for (uint32_t x = 0; x < width; ++x) {
                dst[4 * x] = dst[4 * x + 1] = dst[4 * x + 2] = src[2 * x];
                dst[4 * x + 3] = src[2 * x + 1];
            }
        } else {
            std::memcpy(dst, src, stride);
        }
    }
    return out;
}

void deleteChildren(QSGNode *node)
{
    while (QSGNode *child = node->firstChild()) {
        node->removeChildNode(child);
        delete child;
    }
}

} // namespace

bool KittyImages::Placement::operator==(const Placement &o) const
{
    return imageId == o.imageId && generation == o.generation && layer == o.layer && z == o.z && col == o.col
        && row == o.row && offsetX == o.offsetX && offsetY == o.offsetY && gridCols == o.gridCols
        && gridRows == o.gridRows && width == o.width && height == o.height && srcX == o.srcX && srcY == o.srcY
        && srcWidth == o.srcWidth && srcHeight == o.srcHeight;
}

bool KittyImages::Frame::operator==(const Frame &o) const
{
    return placements == o.placements && cols == o.cols && rows == o.rows && cellPxWidth == o.cellPxWidth
        && cellPxHeight == o.cellPxHeight && cellWidth == o.cellWidth && cellHeight == o.cellHeight && dpr == o.dpr
        && bounds == o.bounds;
}

KittyImages::~KittyImages()
{
    for (const Texture &t : std::as_const(m_textures))
        delete t.texture;
    if (m_iterator)
        ghostty_render_state_image_iterator_free(m_iterator);
}

void KittyImages::freeTexture(uint32_t imageId)
{
    if (auto it = m_textures.find(imageId); it != m_textures.end()) {
        delete it->texture;
        m_textures.erase(it);
    }
}

void KittyImages::collect(GhosttyRenderState state, GhosttyTerminal terminal)
{
    m_next.placements.clear();
    m_shown.clear();
    m_next.cols = m_next.rows = 0;
    ghostty_render_state_get(state, GHOSTTY_RENDER_STATE_DATA_COLS, &m_next.cols);
    ghostty_render_state_get(state, GHOSTTY_RENDER_STATE_DATA_ROWS, &m_next.rows);
    // The cell size the terminal lays images out with: the one its owner
    // reported, which needn't be ours.
    uint16_t cols = 0, rows = 0;
    uint32_t widthPx = 0, heightPx = 0;
    ghostty_terminal_get(terminal, GHOSTTY_TERMINAL_DATA_COLS, &cols);
    ghostty_terminal_get(terminal, GHOSTTY_TERMINAL_DATA_ROWS, &rows);
    ghostty_terminal_get(terminal, GHOSTTY_TERMINAL_DATA_WIDTH_PX, &widthPx);
    ghostty_terminal_get(terminal, GHOSTTY_TERMINAL_DATA_HEIGHT_PX, &heightPx);
    m_next.cellPxWidth = cols ? widthPx / cols : 0;
    m_next.cellPxHeight = rows ? heightPx / rows : 0;

    GhosttyKittyGraphics graphics = nullptr;
    if (ghostty_terminal_get(terminal, GHOSTTY_TERMINAL_DATA_KITTY_GRAPHICS, &graphics) != GHOSTTY_SUCCESS)
        graphics = nullptr;
    if (!m_iterator && ghostty_render_state_image_iterator_new(nullptr, &m_iterator) != GHOSTTY_SUCCESS)
        m_iterator = nullptr;

    if (graphics && m_iterator
        && ghostty_render_state_get(state, GHOSTTY_RENDER_STATE_DATA_IMAGE_ITERATOR, &m_iterator) == GHOSTTY_SUCCESS) {
        while (ghostty_render_state_image_iterator_next(m_iterator)) {
            GhosttyImageProtocol protocol = GHOSTTY_IMAGE_PROTOCOL_MAX_VALUE;
            if (ghostty_render_state_image_get(m_iterator, GHOSTTY_RENDER_STATE_IMAGE_DATA_PROTOCOL, &protocol)
                    != GHOSTTY_SUCCESS
                || protocol != GHOSTTY_IMAGE_PROTOCOL_KITTY)
                continue;
            Placement p;
            GhosttyImageLayer layer = GHOSTTY_IMAGE_LAYER_ABOVE_TEXT;
            const GhosttyRenderStateImageData keys[] = {
                GHOSTTY_RENDER_STATE_IMAGE_DATA_IMAGE_ID,     GHOSTTY_RENDER_STATE_IMAGE_DATA_IMAGE_GENERATION,
                GHOSTTY_RENDER_STATE_IMAGE_DATA_LAYER,        GHOSTTY_RENDER_STATE_IMAGE_DATA_Z,
                GHOSTTY_RENDER_STATE_IMAGE_DATA_VIEWPORT_COL, GHOSTTY_RENDER_STATE_IMAGE_DATA_VIEWPORT_ROW,
                GHOSTTY_RENDER_STATE_IMAGE_DATA_GRID_COLS,    GHOSTTY_RENDER_STATE_IMAGE_DATA_GRID_ROWS,
                GHOSTTY_RENDER_STATE_IMAGE_DATA_CELL_OFFSET_X, GHOSTTY_RENDER_STATE_IMAGE_DATA_CELL_OFFSET_Y,
                GHOSTTY_RENDER_STATE_IMAGE_DATA_PIXEL_WIDTH,  GHOSTTY_RENDER_STATE_IMAGE_DATA_PIXEL_HEIGHT,
                GHOSTTY_RENDER_STATE_IMAGE_DATA_SOURCE_X,     GHOSTTY_RENDER_STATE_IMAGE_DATA_SOURCE_Y,
                GHOSTTY_RENDER_STATE_IMAGE_DATA_SOURCE_WIDTH, GHOSTTY_RENDER_STATE_IMAGE_DATA_SOURCE_HEIGHT,
            };
            // Each pointer's type is the one render.h lists for its key.
            void *values[] = {
                &p.imageId,  &p.generation, &layer,      &p.z,         // uint32, uint64, layer, int32
                &p.col,      &p.row,                                   // int32, int32
                &p.gridCols, &p.gridRows,                              // uint32
                &p.offsetX,  &p.offsetY,                               // uint32
                &p.width,    &p.height,                                // uint32
                &p.srcX,     &p.srcY,     &p.srcWidth, &p.srcHeight,   // uint32
            };
            static_assert(std::size(keys) == std::size(values));
            if (ghostty_render_state_image_get_multi(m_iterator, std::size(keys), keys, values, nullptr)
                != GHOSTTY_SUCCESS)
                continue;
            p.layer = int(layer);
            m_next.placements.push_back(p);
            m_shown.insert(p.imageId);

            // Copy the pixels of an image there's no texture for yet. Only
            // placements with pixels to draw are listed, so they're here.
            const auto tex = m_textures.constFind(p.imageId);
            const auto pending = m_uploads.constFind(p.imageId);
            if ((tex == m_textures.cend() || tex->generation != p.generation)
                && (pending == m_uploads.cend() || pending->first != p.generation)) {
                QImage pixels = copyPixels(ghostty_kitty_graphics_image(graphics, p.imageId));
                if (!pixels.isNull())
                    m_uploads.insert(p.imageId, {p.generation, std::move(pixels)});
            }
        }
    }

    // Keep a texture while its image is on screen or still stored as it
    // was (so scrolling it back in costs nothing); free it once the
    // terminal deletes or replaces the image.
    for (auto it = m_textures.cbegin(); it != m_textures.cend(); ++it) {
        const uint32_t id = it.key();
        if (m_shown.count(id))
            continue;
        uint64_t generation = 0;
        GhosttyKittyGraphicsImage image = graphics ? ghostty_kitty_graphics_image(graphics, id) : nullptr;
        if (!image
            || ghostty_kitty_graphics_image_get(image, GHOSTTY_KITTY_GRAPHICS_IMAGE_DATA_GENERATION, &generation)
                != GHOSTTY_SUCCESS
            || generation != it->generation)
            m_gone.push_back(id);
    }
}

void KittyImages::draw(QQuickWindow *window, QSGNode *belowText, QSGNode *aboveText, qreal cellWidth,
                       qreal cellHeight, qreal dpr, const QRectF &bounds)
{
    bool changed = !m_uploads.isEmpty() || !m_gone.empty();
    for (auto it = m_uploads.begin(); it != m_uploads.end(); ++it) {
        QSGTexture *texture = window->createTextureFromImage(it->second);
        freeTexture(it.key());
        if (!texture)
            continue;
        texture->setFiltering(QSGTexture::Linear);
        m_textures.insert(it.key(), {it->first, texture, it->second.size()});
    }
    m_uploads.clear();

    // Draw order: by layer, then z-index, lowest first.
    std::stable_sort(m_next.placements.begin(), m_next.placements.end(), [](const Placement &a, const Placement &b) {
        return a.layer != b.layer ? a.layer < b.layer : a.z < b.z;
    });
    m_next.cellWidth = cellWidth;
    m_next.cellHeight = cellHeight;
    m_next.dpr = dpr;
    m_next.bounds = bounds;
    if (!changed && m_haveDrawn && m_next == m_drawn)
        return;

    deleteChildren(belowText);
    deleteChildren(aboveText);
    // Pixel values are in the terminal's cell size; scale them to ours. A
    // terminal that was never told its cell size uses ours.
    const qreal sx = m_next.cellPxWidth ? cellWidth / m_next.cellPxWidth : 1.0 / dpr;
    const qreal sy = m_next.cellPxHeight ? cellHeight / m_next.cellPxHeight : 1.0 / dpr;
    const QRectF grid = QRectF(0, 0, m_next.cols * cellWidth, m_next.rows * cellHeight) & bounds;
    for (const Placement &p : m_next.placements) {
        const auto tex = m_textures.constFind(p.imageId);
        if (tex == m_textures.cend() || tex->generation != p.generation || !tex->texture)
            continue;
        const qreal w = p.width ? p.width * sx : p.gridCols * cellWidth;
        const qreal h = p.height ? p.height * sy : p.gridRows * cellHeight;
        const QRectF target(p.col * cellWidth + p.offsetX * sx, p.row * cellHeight + p.offsetY * sy, w, h);
        QRectF source(p.srcX, p.srcY, p.srcWidth ? p.srcWidth : tex->size.width(),
                      p.srcHeight ? p.srcHeight : tex->size.height());
        source &= QRectF(QPointF(0, 0), tex->size);
        const QRectF shown = target & grid;
        if (shown.isEmpty() || source.isEmpty() || target.isEmpty())
            continue;
        // Crop the source by the same share the grid cut off the target.
        const qreal kx = source.width() / target.width(), ky = source.height() / target.height();
        source = QRectF(source.x() + (shown.x() - target.x()) * kx, source.y() + (shown.y() - target.y()) * ky,
                        shown.width() * kx, shown.height() * ky);

        QSGImageNode *node = window->createImageNode();
        node->setTexture(tex->texture);
        node->setOwnsTexture(false);
        node->setFiltering(QSGTexture::Linear);
        node->setRect(shown);
        node->setSourceRect(source);
        (p.layer == GHOSTTY_IMAGE_LAYER_ABOVE_TEXT ? aboveText : belowText)->appendChildNode(node);
    }
    // No node uses these now.
    for (uint32_t id : m_gone)
        freeTexture(id);
    m_gone.clear();
    m_drawn = m_next;
    m_haveDrawn = true;
}

void KittyImages::clear(QSGNode *belowText, QSGNode *aboveText)
{
    deleteChildren(belowText);
    deleteChildren(aboveText);
    for (const Texture &t : std::as_const(m_textures))
        delete t.texture;
    m_textures.clear();
    m_uploads.clear();
    m_gone.clear();
    m_shown.clear();
    m_next = {};
    m_drawn = {};
    m_haveDrawn = false;
}
