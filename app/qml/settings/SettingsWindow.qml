import QtQuick
import QtQuick.Effects
import LittleArms
import "../SettingsSchema.js" as Schema

// Rex's Settings window as an overlay card: Hyprland would tile a second
// window, so Settings opens over the workspace instead. A sidebar of pages
// with a search spotlight on top, the page on the right.
Item {
    id: settings
    property bool open: false
    property string pageId: "general"
    property string query: ""
    signal closed()

    visible: open || card.opacity > 0
    // Stop intercepting clicks the moment closing starts, even while fading out.
    enabled: open

    function show(p) {
        if (p) pageId = Schema.page(p) ? p : "general";
        search.text = "";
        open = true;
        search.forceActiveFocus();
    }
    function hide() {
        if (!open) return;
        open = false;
        closed();
    }
    function toggle(p) { open ? hide() : show(p); }
    // Back from a sheet Settings opened: give it the keyboard again.
    function refocus() { if (open) card.forceActiveFocus(); }
    function go(p) {
        search.text = "";
        pageId = p;
        card.forceActiveFocus();
    }
    // Keep the chosen page's row in view when the list scrolls (a short
    // window), however it was chosen: click, keys or a command.
    onPageIdChanged: Qt.callLater(revealPage)
    // And when Settings opens, or the list's room changes (the window was
    // resized while it was closed or open).
    onOpenChanged: if (open) Qt.callLater(revealPage)
    function revealPage() {
        const i = Schema.pages.findIndex(p => p.id === pageId);
        if (i < 0 || !pageList) return;
        const rowH = 30 + 2, top = i * rowH, bottom = top + 30;
        if (top < pageList.contentY) pageList.contentY = top;
        else if (bottom > pageList.contentY + pageList.height)
            pageList.contentY = Math.max(0, bottom - pageList.height);
    }
    function step(delta) {
        const i = Schema.pages.findIndex(p => p.id === pageId);
        const next = Math.max(0, Math.min(Schema.pages.length - 1, i + delta));
        go(Schema.pages[next].id);
    }

    readonly property var pageInfo: Schema.page(pageId)

    // The workspace dims behind Settings; clicking it closes Settings.
    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: settings.open ? 0.42 : 0
        Behavior on opacity { NumberAnimation { duration: Style.ms(140) } }
        // Every button and the wheel stop here, so nothing reaches the
        // terminals underneath while Settings is open.
        MouseArea { anchors.fill: parent; enabled: settings.open; acceptedButtons: Qt.AllButtons
            onClicked: mouse => { if (mouse.button === Qt.LeftButton) settings.hide(); }; onWheel: wheel => wheel.accepted = true }
    }

    Rectangle {
        id: card
        width: Math.min(860, settings.width - 48)
        height: Math.min(600, settings.height - 48)
        anchors.centerIn: parent
        radius: Style.r(14)
        color: Style.t.card
        border.width: 1
        border.color: Style.t.popoverBorder
        opacity: settings.open ? 1 : 0
        scale: settings.open ? 1 : 0.97
        focus: settings.open
        Behavior on opacity { NumberAnimation { duration: Style.ms(140); easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: Style.ms(160); easing.type: Easing.OutCubic } }

        // No layer effects under the software renderer, which can't draw them
        // (the card would vanish); it goes without its shadow instead.
        layer.enabled: GraphicsInfo.api !== GraphicsInfo.Software
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: "#000000"
            shadowOpacity: 0.32
            shadowBlur: 0.6
            shadowVerticalOffset: 4
        }

        Keys.onEscapePressed: event => {
            if (event.isAutoRepeat) return;
            Nav.holdKey(event.key, event.nativeScanCode);
            settings.hide();
        }
        Keys.onUpPressed: settings.step(-1)
        Keys.onDownPressed: settings.step(1)
        Keys.onPressed: event => {
            if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_F) {
                search.forceActiveFocus();
                event.accepted = true;
            }
        }

        // Swallow clicks so they don't reach the backdrop.
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onClicked: card.forceActiveFocus()
            onWheel: wheel => wheel.accepted = false }

        // Sidebar: darker, with the card's left corners.
        Rectangle {
            id: side
            width: 214
            height: parent.height
            radius: card.radius
            color: Style.t.chrome
            Rectangle {
                anchors.right: parent.right
                width: card.radius
                height: parent.height
                color: parent.color
            }
            Rectangle {
                anchors.right: parent.right
                width: 1
                height: parent.height
                color: Style.t.cardBorder
            }

            Rectangle {
                id: searchBox
                x: 12
                y: 14
                width: parent.width - 24
                height: 28
                radius: Style.r(8)
                color: Style.t.field
                border.width: 1
                border.color: search.activeFocus ? Qt.alpha(Style.t.accent, 0.8) : Style.t.cardBorder
                Icon {
                    id: glass
                    name: "search"
                    size: 13
                    color: Style.t.textTertiary
                    anchors.left: parent.left
                    anchors.leftMargin: 9
                    anchors.verticalCenter: parent.verticalCenter
                }
                TextInput {
                    id: search
                    anchors.left: glass.right
                    anchors.leftMargin: 7
                    anchors.right: clear.left
                    anchors.rightMargin: 4
                    anchors.verticalCenter: parent.verticalCenter
                    color: Style.t.text
                    selectionColor: Style.t.accent
                    selectedTextColor: Style.t.onAccent
                    font.family: Style.uiFont
                    font.pixelSize: 13
                    clip: true
                    onTextChanged: settings.query = text.trim()
                    // One fresh press, one step: a held Escape doesn't clear,
                    // close and then reach the shell.
                    Keys.onEscapePressed: event => {
                        if (event.isAutoRepeat) return;
                        Nav.holdKey(event.key, event.nativeScanCode);
                        if (text) text = "";
                        else settings.hide();
                    }
                    Keys.onDownPressed: card.forceActiveFocus()
                    Text {
                        visible: !search.text
                        text: "Search"
                        color: Style.t.textPlaceholder
                        font: search.font
                    }
                }
                Icon {
                    id: clear
                    visible: !!search.text
                    name: "circle-x"
                    size: 14
                    color: Style.t.textTertiary
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    MouseArea { anchors.fill: parent; anchors.margins: -4; onClicked: search.text = "" }
                }
            }

            // The page list scrolls below Search when the window is too short
            // to show it all.
            Flickable {
                id: pageList
                anchors.top: searchBox.bottom
                anchors.topMargin: 12
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 8
                width: parent.width
                contentWidth: width
                contentHeight: pageColumn.height
                clip: true
                interactive: contentHeight > height
                boundsBehavior: Flickable.StopAtBounds
                onHeightChanged: Qt.callLater(settings.revealPage)
                Column {
                    id: pageColumn
                    x: 8
                    width: pageList.width - 16
                    spacing: 2

                    Repeater {
                        model: Schema.pages
                        delegate: Rectangle {
                            id: entry
                            required property var modelData
                            readonly property bool chosen: !settings.query && settings.pageId === modelData.id
                            readonly property bool terminal: modelData.id === "terminal"
                            width: parent.width
                            height: 30
                            radius: Style.capsule(height)
                            color: chosen ? Style.t.containerActive
                                 : mouse.containsMouse ? Qt.alpha(Style.t.text, 0.05) : "transparent"
                            border.width: chosen ? 1 : 0
                            border.color: Qt.lighter(Style.t.containerActive, 1.45)

                            Rectangle {
                                id: tile
                                x: 7
                                anchors.verticalCenter: parent.verticalCenter
                                width: 20
                                height: 20
                                radius: Style.r(5)
                                // The terminal tile stays dark, like a terminal, so its green prompt reads.
                                color: entry.terminal ? (Style.t.mode === "light" ? Style.t.text : Qt.darker(Style.t.field, 1.3)) : Style.t.palette[entry.modelData.tint]
                                border.width: entry.terminal ? 1 : 0
                                border.color: Style.t.popoverBorder
                                Icon {
                                    anchors.centerIn: parent
                                    name: entry.modelData.icon
                                    size: 13
                                    stroke: 2
                                    color: entry.terminal ? Style.t.palette[2] : (Style.t.onPalette ? Style.t.onPalette[entry.modelData.tint] : "#ffffff")
                                }
                            }
                            Text {
                                anchors.left: tile.right
                                anchors.leftMargin: 9
                                anchors.verticalCenter: parent.verticalCenter
                                text: entry.modelData.title
                                color: entry.chosen ? Style.t.text : Qt.alpha(Style.t.text, 0.86)
                                font.family: Style.uiFont
                                font.pixelSize: 13
                                font.weight: entry.chosen ? Font.Medium : Font.Normal
                                renderType: Text.NativeRendering
                            }
                            MouseArea {
                                id: mouse
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: settings.go(entry.modelData.id)
                            }
                        }
                    }
                }
            }
        }

        Item {
            id: content
            anchors.left: side.right
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            clip: true

            // Generic pages and search results come from the schema.
            SettingsPage {
                anchors.fill: parent
                visible: !!settings.query || !settings.pageInfo || !settings.pageInfo.file
                pageId: settings.pageId
                query: settings.query
                onNavigate: p => settings.go(p)
            }

            // Custom pages load by file name, so pages added later slot in.
            Loader {
                id: custom
                anchors.fill: parent
                active: !settings.query && !!settings.pageInfo && !!settings.pageInfo.file
                source: active ? Qt.resolvedUrl(settings.pageInfo.file) : ""
            }
            Connections {
                target: custom.item
                ignoreUnknownSignals: true
                function onNavigate(p) { settings.go(p); }
            }
            Column {
                visible: custom.active && custom.status === Loader.Error
                x: 28
                y: 22
                spacing: 10
                Text {
                    text: settings.pageInfo ? settings.pageInfo.title : ""
                    color: Style.t.text
                    font.family: Style.uiFont
                    font.pixelSize: 20
                    font.weight: Font.DemiBold
                }
                Text {
                    text: "Nothing to set here yet."
                    color: Style.t.textSecondary
                    font.family: Style.uiFont
                    font.pixelSize: 13
                }
            }

            IconButton {
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 12
                icon: "x"
                onClicked: settings.hide()
            }
        }
    }
}
