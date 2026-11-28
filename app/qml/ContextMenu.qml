import QtQuick
import QtQuick.Controls.Basic as C
import QtQuick.Effects
import LittleArms

// A menu in Rex's style: a dark rounded panel with icon + title + shortcut
// rows, the hovered row filled with the accent. Items are plain objects:
//   { title, icon, shortcut, enabled, run: function() {} } or { separator: true }
C.Popup {
    id: menu
    property var items: []
    property int hovered: -1
    property real menuWidth: 244
    // While navigating with keys, ignore synthetic hover events caused by the
    // list scrolling under a stationary pointer until the pointer actually moves.
    property bool keyboardMode: false
    property real lastX: -1
    property real lastY: -1
    property real lockX: -1
    property real lockY: -1
    property int hoveredRow: -1
    property bool countedOpen: false

    padding: 5
    margins: 8
    modal: false
    focus: true
    closePolicy: C.Popup.CloseOnEscape | C.Popup.CloseOnPressOutside
    implicitWidth: menuWidth
    onVisibleChanged: {
        if (visible && !countedOpen) { countedOpen = true; Nav.openMenus++; }
        else if (!visible && countedOpen) { countedOpen = false; Nav.openMenus = Math.max(0, Nav.openMenus - 1); }
    }
    Component.onDestruction: if (countedOpen) { countedOpen = false; Nav.openMenus = Math.max(0, Nav.openMenus - 1); }

    function matchesShortcut(event, spec) {
        if (!spec || typeof spec !== "string") return false;
        const parts = spec.split("+").map(p => p.trim()).filter(p => p);
        if (parts.length < 2) return false;
        let wantMods = Qt.NoModifier;
        for (let i = 0; i < parts.length - 1; i++) {
            const m = parts[i].toLowerCase();
            if (m === "ctrl") wantMods |= Qt.ControlModifier;
            else if (m === "shift") wantMods |= Qt.ShiftModifier;
            else if (m === "alt") wantMods |= Qt.AltModifier;
            else if (m === "meta" || m === "super") wantMods |= Qt.MetaModifier;
            else return false;
        }
        const evMods = event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.ShiftModifier | Qt.MetaModifier);
        if (evMods !== wantMods) return false;
        const k = parts[parts.length - 1];
        if (k.length === 1) {
            const upper = k.toUpperCase();
            if (upper >= "A" && upper <= "Z") return event.key === upper.charCodeAt(0);
            if (k === ",") return event.key === Qt.Key_Comma;
            if (k === ".") return event.key === Qt.Key_Period;
            return event.key === k.charCodeAt(0);
        }
        const kl = k.toLowerCase();
        if (kl === "enter" || kl === "return") return event.key === Qt.Key_Return || event.key === Qt.Key_Enter;
        if (kl === "tab") return event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab;
        return false;
    }

    function currentPointerPos() {
        if (lastX >= 0) return Qt.point(lastX, lastY);
        if (bgTracker.hovered) return bgTracker.point.scenePosition;
        return null;
    }

    function lockPointer() {
        const p = currentPointerPos();
        if (p) {
            keyboardMode = true;
            lockX = p.x;
            lockY = p.y;
        }
    }

    function handleEnter(scenePos, index, sep) {
        hoveredRow = index;
        handleHover(scenePos, index, sep);
    }

    function handleExit(index) {
        if (hoveredRow === index) {
            hoveredRow = -1;
            if (!keyboardMode) {
                lastX = -1;
                lastY = -1;
                if (hovered === index) hovered = -1;
            }
        } else if (!keyboardMode && hovered === index) {
            hovered = -1;
        }
    }

    function handleHover(scenePos, index, sep) {
        lastX = scenePos.x;
        lastY = scenePos.y;
        if (keyboardMode) {
            if (Math.abs(scenePos.x - lockX) <= 0.5 && Math.abs(scenePos.y - lockY) <= 0.5)
                return;
            keyboardMode = false;
        }
        hovered = sep ? -1 : index;
    }

    function isEnabled(i) {
        return i >= 0 && i < items.length && !items[i].separator && items[i].enabled !== false;
    }

    function reveal(idx) {
        if (idx < 0 || idx >= items.length) return;
        let top = 0;
        for (let i = 0; i < idx; i++) top += items[i].separator ? 9 : 26;
        const bottom = top + (items[idx].separator ? 9 : 26);
        if (top < rows.contentY) rows.contentY = top;
        else if (bottom > rows.contentY + rows.height) rows.contentY = Math.max(0, bottom - rows.height);
    }

    function step(delta) {
        const n = items.length;
        if (!n) return;
        let idx = hovered < 0 ? (delta > 0 ? -1 : n) : hovered;
        for (let k = 0; k < n; k++) {
            idx = (idx + delta + n) % n;
            if (isEnabled(idx)) {
                lockPointer();
                hovered = idx;
                reveal(idx);
                return;
            }
        }
    }

    function jump(first) {
        const n = items.length;
        for (let k = 0; k < n; k++) {
            const idx = first ? k : n - 1 - k;
            if (isEnabled(idx)) {
                lockPointer();
                hovered = idx;
                reveal(idx);
                return;
            }
        }
    }

    function activate(idx) {
        if (!isEnabled(idx)) return;
        const run = items[idx].run;
        menu.close();
        if (run) run();
    }

    function openAt(item, x, y) {
        Nav.engaged = true;
        parent = item;
        menu.x = x;
        menu.y = y;
        hovered = -1;
        keyboardMode = false;
        lastX = -1;
        lastY = -1;
        lockX = -1;
        lockY = -1;
        hoveredRow = -1;
        rows.contentY = 0;
        open();
        rows.forceActiveFocus();
    }

    enter: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Style.ms(90) } }

    background: Rectangle {
        color: Style.t.container
        radius: Style.r(10)
        border.width: 1
        border.color: Style.t.popoverBorder
        HoverHandler { id: bgTracker }
        // No layer effects under the software renderer, which can't draw them
        // (the card would vanish); it goes without its shadow instead.
        layer.enabled: GraphicsInfo.api !== GraphicsInfo.Software
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowOpacity: 0.5
            shadowBlur: 0.7
            shadowVerticalOffset: 6
        }
    }

    // Taller than the window allows (many hosts in a short window), the
    // rows scroll inside the menu.
    contentItem: Flickable {
        id: rows
        focus: true
        implicitHeight: column.implicitHeight
        contentHeight: column.implicitHeight
        clip: true
        interactive: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds
        Keys.onPressed: event => {
            const mods = event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.ShiftModifier | Qt.MetaModifier);
            if (mods !== Qt.NoModifier) {
                for (let i = 0; i < menu.items.length; i++) {
                    const it = menu.items[i];
                    if (it && !it.separator && menu.matchesShortcut(event, it.shortcut)) {
                        event.accepted = true;
                        if (event.isAutoRepeat) return;
                        if (menu.isEnabled(i)) {
                            Nav.holdKey(event.key, event.nativeScanCode);
                            menu.activate(i);
                        }
                        return;
                    }
                }
                return;
            }
            if (event.key === Qt.Key_Escape) {
                event.accepted = true;
                if (event.isAutoRepeat) return;
                Nav.holdKey(event.key, event.nativeScanCode);
                menu.close();
            } else if (event.key === Qt.Key_Down) {
                menu.step(1);
                event.accepted = true;
            } else if (event.key === Qt.Key_Up) {
                menu.step(-1);
                event.accepted = true;
            } else if (event.key === Qt.Key_Home) {
                menu.jump(true);
                event.accepted = true;
            } else if (event.key === Qt.Key_End) {
                menu.jump(false);
                event.accepted = true;
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                event.accepted = true;
                if (event.isAutoRepeat) return;
                Nav.holdKey(event.key, event.nativeScanCode);
                menu.activate(menu.hovered);
            }
        }
    Column {
        id: column
        width: menu.availableWidth
        spacing: 0

        Repeater {
            model: menu.items
            delegate: Item {
                id: row
                required property var modelData
                required property int index
                readonly property bool sep: !!modelData.separator
                readonly property bool enabledItem: !sep && modelData.enabled !== false
                readonly property bool lit: menu.hovered === index && enabledItem
                width: column.width
                height: sep ? 9 : 26

                Rectangle {
                    visible: row.sep
                    anchors.verticalCenter: parent.verticalCenter
                    x: 8
                    width: parent.width - 16
                    height: 1
                    color: Style.t.divider
                    opacity: 0.6
                }
                Rectangle {
                    visible: !row.sep
                    anchors.fill: parent
                    radius: Style.r(6)
                    color: row.lit ? Style.t.accent : "transparent"
                }
                Row {
                    visible: !row.sep
                    anchors.left: parent.left
                    anchors.leftMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8
                    opacity: row.enabledItem ? 1 : 0.4
                    Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        name: row.modelData.icon || ""
                        size: 15
                        visible: !!row.modelData.icon
                        color: row.lit ? Style.t.onAccent : Style.t.textSecondary
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        // What the icon and the shortcut or status leave, so a
                        // long name elides instead of running into it.
                        width: Math.max(0, Math.min(implicitWidth, row.width - 20 - (row.modelData.icon ? 23 : 0)
                                                    - (row.modelData.shortcut ? shortcutLabel.implicitWidth + 12 : 0)))
                        elide: Text.ElideRight
                        text: row.modelData.title || ""
                        textFormat: Text.PlainText
                        color: row.lit ? Style.t.onAccent : Style.t.text
                        font.family: Style.uiFont
                        font.pixelSize: 13
                        renderType: Text.NativeRendering
                    }
                }
                Text {
                    id: shortcutLabel
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !row.sep && !!row.modelData.shortcut
                    opacity: row.enabledItem ? 1 : 0.4
                    text: row.modelData.shortcut || ""
                    color: row.lit ? Qt.alpha(Style.t.onAccent, 0.8) : Style.t.textTertiary
                    font.family: Style.uiFont
                    font.pixelSize: 12
                    renderType: Text.NativeRendering
                }
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    onEntered: menu.handleEnter(mapToItem(null, mouseX, mouseY), row.index, row.sep)
                    onPositionChanged: mouse => menu.handleHover(mapToItem(null, mouse.x, mouse.y), row.index, row.sep)
                    onExited: menu.handleExit(row.index)
                    onClicked: if (!row.sep) menu.activate(row.index)
                }
            }
        }
    }
}
}
