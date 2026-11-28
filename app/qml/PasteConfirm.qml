import QtQuick
import QtQuick.Effects
import LittleArms

// Asked before a paste that could run commands on its own: text with line
// breaks into a program that hasn't asked for bracketed paste (each line
// would run as it lands), or text that would end a bracketed paste early.
// Ghostty asks the same.
Item {
    id: sheet
    property bool open: false
    property string text: ""
    property var go: null
    // Why it asks: "lines" (line breaks without bracketed paste) or
    // "marker" (text that would end a bracketed paste early).
    property string reason: "lines"
    signal closed()

    visible: opacity > 0.01
    enabled: open
    opacity: open ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Style.ms(100); easing.type: Easing.OutCubic } }

    function ask(t, onPaste, why) {
        text = t;
        go = onPaste;
        reason = why || "lines";
        open = true;
        card.forceActiveFocus();
    }
    function refocus() { card.forceActiveFocus(); }
    function plainEnter(event) {
        return !event.isAutoRepeat && (event.modifiers & ~Qt.KeypadModifier) === Qt.NoModifier;
    }
    // `key`: the key that approved it, still held, whose repeats mustn't
    // reach the terminal as more Enters.
    function finish(paste, key) {
        const run = paste ? go : null;
        go = null;
        open = false;
        closed();
        if (run) run(key || 0);
    }

    // The first lines, as they'd be typed.
    readonly property string preview: {
        const lines = text.split(/\r\n|\r|\n/);
        const shown = lines.slice(0, 4).map(l => l.length > 80 ? l.slice(0, 79) + "…" : l);
        if (lines.length > 4) shown.push("… " + (lines.length - 4) + " more line" + (lines.length - 4 === 1 ? "" : "s"));
        return shown.join("\n");
    }

    Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.35) }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onClicked: mouse => { if (mouse.button === Qt.LeftButton) sheet.finish(false); }
        onWheel: wheel => wheel.accepted = true
    }

    component SheetButton: Rectangle {
        id: btn
        property string text: ""
        property bool primary: false
        signal clicked()
        width: label.implicitWidth + 28
        height: 30
        radius: Style.capsule(30)
        color: primary ? Style.t.accent : btnMouse.containsMouse ? Style.t.containerActive : Style.t.field
        Text {
            id: label
            anchors.centerIn: parent
            text: btn.text
            color: btn.primary ? Style.t.onAccent : Style.t.text
            font.family: Style.uiFont
            font.pixelSize: 13
            font.weight: btn.primary ? Font.DemiBold : Font.Normal
            renderType: Text.NativeRendering
        }
        MouseArea {
            id: btnMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: btn.clicked()
        }
    }

    Rectangle {
        id: card
        width: Math.min(420, sheet.width - 24)
        height: Math.min(column.implicitHeight + 32, sheet.height - 24)
        x: (sheet.width - width) / 2
        y: Math.max(12, (sheet.height - height) / 3)
        radius: Style.r(14)
        color: Style.t.container
        border.width: 1
        border.color: Style.t.popoverBorder
        clip: true
        scale: sheet.open ? 1 : 0.98
        Behavior on scale { NumberAnimation { duration: Style.ms(120); easing.type: Easing.OutCubic } }
        // No layer effects under the software renderer, which can't draw them.
        layer.enabled: GraphicsInfo.api !== GraphicsInfo.Software
        layer.effect: MultiEffect { shadowEnabled: true; shadowOpacity: 0.45; shadowBlur: 0.8; shadowVerticalOffset: 8 }

        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
        Keys.onEscapePressed: event => {
            if (event.isAutoRepeat) return;
            Nav.holdKey(event.key, event.nativeScanCode);
            sheet.finish(false);
        }
        // Only a fresh, plain Enter pastes: not a shortcut that has Enter in
        // it (Ctrl+Alt+Enter) or a key held from before the question.
        Keys.onReturnPressed: event => { if (sheet.plainEnter(event)) sheet.finish(true, event.key); }
        Keys.onEnterPressed: event => { if (sheet.plainEnter(event)) sheet.finish(true, event.key); }
        // Nothing else typed while it's up reaches a terminal.
        Keys.onPressed: event => event.accepted = true

        Column {
            id: column
            x: 16
            y: 16
            width: parent.width - 32
            spacing: 12

            Text {
                width: parent.width
                text: sheet.reason === "marker" ? "Paste text that ends a bracketed paste?" : "Paste text with line breaks?"
                color: Style.t.text
                font.family: Style.uiFont
                font.pixelSize: 15
                font.weight: Font.DemiBold
                wrapMode: Text.Wrap
                renderType: Text.NativeRendering
            }
            Text {
                width: parent.width
                text: sheet.reason === "marker"
                      ? "It contains the marker that ends a bracketed paste, so whatever follows it reaches the program as typed input."
                      : "The program in this pane hasn't asked for bracketed paste, so each line runs as soon as it's pasted."
                color: Style.t.textSecondary
                font.family: Style.uiFont
                font.pixelSize: 12
                wrapMode: Text.Wrap
                renderType: Text.NativeRendering
            }
            Rectangle {
                width: parent.width
                height: previewText.implicitHeight + 16
                radius: Style.r(8)
                color: Style.t.field
                Text {
                    id: previewText
                    x: 10
                    y: 8
                    width: parent.width - 20
                    text: sheet.preview
                    textFormat: Text.PlainText
                    color: Style.t.text
                    font.family: Style.monoFont
                    font.pixelSize: 12
                    elide: Text.ElideRight
                    renderType: Text.NativeRendering
                }
            }
            Item {
                width: parent.width
                height: 30
                Row {
                    anchors.right: parent.right
                    spacing: 8
                    SheetButton { text: "Cancel"; onClicked: sheet.finish(false) }
                    SheetButton { text: "Paste"; primary: true; onClicked: sheet.finish(true) }
                }
            }
        }
    }
}
