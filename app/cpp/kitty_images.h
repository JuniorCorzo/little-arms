#pragma once

#include "terminal_core.h"

#include <QHash>
#include <QImage>
#include <QRectF>

#include <unordered_set>
#include <vector>

class QQuickWindow;
class QSGNode;
class QSGTexture;

// The Kitty graphics images of one terminal view. libghostty-vt stores what
// programs send and its render state lists where each placement goes; this
// turns that into textures and scene graph nodes. Everything runs on the
// render thread, in two steps so the terminal stays locked only for copies:
//
//   collect() with core->mutex held, right after ghostty_render_state_update,
//   copies the placements and the pixels of images it has no texture for.
//   Apart from those copies its work is linear in the placements and
//   textures, since it holds up the terminal's output.
//
//   draw() without the lock uploads those pixels and rebuilds two layers:
//   images under the text (negative z) and images over it.
//
// Placements come from the render state's image list, so they follow
// scrolling and scrollback, and include Unicode placeholder (virtual)
// placements, positioned from their cells.
class KittyImages
{
public:
    KittyImages() = default;
    ~KittyImages();
    KittyImages(const KittyImages &) = delete;
    KittyImages &operator=(const KittyImages &) = delete;

    // Call with the terminal locked, after updating `state` from `terminal`.
    void collect(GhosttyRenderState state, GhosttyTerminal terminal);
    // Call without the lock. `cellWidth` and `cellHeight` are the view's
    // cells in item units, `dpr` its device pixel ratio, and `bounds` the
    // item's rectangle; images are clipped to the grid inside it.
    void draw(QQuickWindow *window, QSGNode *belowText, QSGNode *aboveText, qreal cellWidth, qreal cellHeight,
              qreal dpr, const QRectF &bounds);
    // No terminal to draw: drop every image node and texture.
    void clear(QSGNode *belowText, QSGNode *aboveText);

private:
    struct Placement {
        uint32_t imageId = 0;
        uint64_t generation = 0;
        int layer = 0; // a GhosttyImageLayer
        int32_t z = 0;
        int32_t col = 0, row = 0;
        uint32_t offsetX = 0, offsetY = 0;
        uint32_t gridCols = 0, gridRows = 0;
        uint32_t width = 0, height = 0; // drawn size, in the terminal's pixels
        uint32_t srcX = 0, srcY = 0, srcWidth = 0, srcHeight = 0;
        bool operator==(const Placement &o) const;
    };
    struct Texture {
        uint64_t generation = 0;
        QSGTexture *texture = nullptr;
        QSize size;
    };
    // What draw() last built from, to skip rebuilding an unchanged frame.
    struct Frame {
        std::vector<Placement> placements;
        uint16_t cols = 0, rows = 0;
        uint32_t cellPxWidth = 0, cellPxHeight = 0;
        qreal cellWidth = 0, cellHeight = 0, dpr = 0;
        QRectF bounds;
        bool operator==(const Frame &o) const;
    };

    void freeTexture(uint32_t imageId);

    GhosttyRenderStateImageIterator m_iterator = nullptr;
    // Filled by collect(), used by draw().
    Frame m_next;
    QHash<uint32_t, std::pair<uint64_t, QImage>> m_uploads; // id -> generation, pixels
    std::vector<uint32_t> m_gone; // ids whose image the terminal no longer has
    std::unordered_set<uint32_t> m_shown; // ids with a placement in m_next
    // Owned by draw().
    QHash<uint32_t, Texture> m_textures;
    Frame m_drawn;
    bool m_haveDrawn = false;
};
