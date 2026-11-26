import QtQuick
import QtQuick.Effects
import LittleArms

// Lays out the active window's panes from the server's view. Rects in the
// view are fractions of the window, so every pane is placed directly; the
// model is keyed by block id so terminals survive view updates.
Item {
    id: area
    property var view: null
    property var blocks: ({})
    property bool leaderActive: false
    property real fontSize: 13
    signal leaderKey(string text, int key, int modifiers)

    readonly property real gap: Style.gap
    readonly property var activeWindow: {
        if (!view || !view.windows) return null;
        for (let i = 0; i < view.windows.length; i++)
            if (view.windows[i].window_id === view.active_window_id) return view.windows[i];
        return null;
    }
    readonly property string focusedBlockId: activeWindow && activeWindow.focused_block_id ? activeWindow.focused_block_id : ""

    onViewChanged: sync()
    onActiveWindowChanged: sync()

    function collect(node, layerIndex, floating, out) {
        if (!node) return;
        if (node.block_id) {
            out.push({ blockId: node.block_id, rx: node.rect[0], ry: node.rect[1], rw: node.rect[2], rh: node.rect[3],
                       floating: floating, layerIndex: layerIndex });
        } else if (node.split) {
            collect(node.split.before, layerIndex, floating, out);
            collect(node.split.after, layerIndex, floating, out);
        }
    }

    function sync() {
        const items = [];
        const win = activeWindow;
        if (win) {
            const zoomed = win.zoomed_block_id || win.tiled_zoomed_block_id;
            if (zoomed) {
                items.push({ blockId: zoomed, rx: 0, ry: 0, rw: 1, rh: 1, floating: false, layerIndex: 0 });
            } else {
                for (let i = 0; i < win.layers.length; i++) {
                    const layer = win.layers[i];
                    if (layer.state === "minimized") continue;
                    collect(layer.layout, i, layer.kind !== "tiled", items);
                }
            }
        }
        const wanted = {};
        for (const item of items) wanted[item.blockId] = item;
        for (let i = panes.count - 1; i >= 0; i--)
            if (!wanted[panes.get(i).blockId]) panes.remove(i);
        for (const item of items) {
            let found = -1;
            for (let i = 0; i < panes.count; i++)
                if (panes.get(i).blockId === item.blockId) { found = i; break; }
            if (found < 0) panes.append(item);
            else panes.set(found, item);
        }
    }

    function focusActive() {
        for (let i = 0; i < repeater.count; i++) {
            const card = repeater.itemAt(i);
            if (card && card.blockId === focusedBlockId) {
                card.takeFocus();
                return;
            }
        }
    }
    onFocusedBlockIdChanged: Qt.callLater(focusActive)

    ListModel { id: panes }

    Repeater {
        id: repeater
        model: panes
        delegate: PaneCard {
            required property string blockId
            required property real rx
            required property real ry
            required property real rw
            required property real rh
            required property bool floating
            required property int layerIndex

            paneBlockId: blockId
            info: area.blocks[blockId] || ({})
            focused: blockId === area.focusedBlockId
            floatingPane: floating
            z: layerIndex
            fontSize: area.fontSize
            leaderActive: area.leaderActive
            onLeaderKey: (text, key, modifiers) => area.leaderKey(text, key, modifiers)

            // Neighbouring cards sit one gap apart; outer edges are flush
            // with the area, which carries the window margin.
            x: rx * (area.width + area.gap)
            y: ry * (area.height + area.gap)
            width: rw * (area.width + area.gap) - area.gap
            height: rh * (area.height + area.gap) - area.gap

            layer.enabled: floating
            layer.effect: MultiEffect { shadowEnabled: true; shadowOpacity: 0.55; shadowBlur: 0.8; shadowVerticalOffset: 8 }

            Behavior on x { enabled: !Style.reduceMotion; NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            Behavior on y { enabled: !Style.reduceMotion; NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            Behavior on width { enabled: !Style.reduceMotion; NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            Behavior on height { enabled: !Style.reduceMotion; NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
        }
    }
}
