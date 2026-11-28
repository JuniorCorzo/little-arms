import QtQuick
import QtQuick.Effects
import QtQuick.Window
import LittleArms
import "../SettingsSchema.js" as Schema

// Rex's Settings window as an overlay card: sidebar with Search Settings,
// live Server status row at top, grouped page sections, and a content area
// with Back/Forward (< >) navigation for sub-pages.
Item {
    id: settings
    property bool open: false
    property string pageId: "general"
    property string query: ""
    property var history: ["general"]
    property int historyIndex: 0
    signal closed()

    visible: open || card.opacity > 0
    enabled: open

    readonly property var pageInfo: Schema.page(pageId)
    readonly property string activeSidebarId: Schema.topPageId(pageId)
    readonly property bool canGoBack: historyIndex > 0
    readonly property bool canGoForward: historyIndex < history.length - 1
    readonly property string serverStatusText: {
        const h = Remote.localHost;
        if (!h) return "Offline";
        if (h.state === "online") return "Running";
        return Remote.stateLabel(h);
    }

    function show(p) {
        const target = p && Schema.page(p) ? p : pageId || "general";
        search.text = "";
        if (target !== pageId) pushPage(target);
        open = true;
        search.forceActiveFocus();
    }
    function hide() {
        Nav.recordingShortcut = false;
        if (!open) return;
        open = false;
        closed();
    }
    function toggle(p) { open ? hide() : show(p); }
    function refocus() { if (open) card.forceActiveFocus(); }

    function pushPage(p) {
        if (!Schema.page(p)) return;
        if (p === pageId) return;
        const next = history.slice(0, historyIndex + 1);
        next.push(p);
        history = next;
        historyIndex = next.length - 1;
        pageId = p;
    }
    function go(p) {
        search.text = "";
        pushPage(p);
        card.forceActiveFocus();
    }
    function goBack() {
        if (!canGoBack) return;
        search.text = "";
        historyIndex--;
        pageId = history[historyIndex];
    }
    function goForward() {
        if (!canGoForward) return;
        search.text = "";
        historyIndex++;
        pageId = history[historyIndex];
    }

    onPageIdChanged: Qt.callLater(revealPage)
    onOpenChanged: if (open) Qt.callLater(revealPage)
    function revealPage() {
        const i = Schema.pages.findIndex(p => p.id === activeSidebarId);
        if (i < 0 || !pageList) return;
        const approxY = i * 36;
        if (approxY < pageList.contentY) pageList.contentY = approxY;
        else if (approxY + 48 > pageList.contentY + pageList.height)
            pageList.contentY = Math.max(0, approxY + 48 - pageList.height);
    }
    function step(delta) {
        const i = Schema.pages.findIndex(p => p.id === activeSidebarId);
        const next = Math.max(0, Math.min(Schema.pages.length - 1, i + delta));
        go(Schema.pages[next].id);
    }

    // Dimmed workspace backdrop.
    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: settings.open ? 0.44 : 0
        Behavior on opacity { NumberAnimation { duration: Style.ms(140) } }
        MouseArea {
            anchors.fill: parent
            enabled: settings.open
            acceptedButtons: Qt.AllButtons
            onClicked: mouse => { if (mouse.button === Qt.LeftButton) settings.hide(); }
            onWheel: wheel => wheel.accepted = true
        }
    }

    Rectangle {
        id: card
        width: Math.min(920, settings.width - 48)
        height: Math.min(680, settings.height - 48)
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

        RectangularShadow {
            z: -1
            anchors.fill: parent
            radius: parent.radius
            offset.y: 10
            blur: 32
            spread: -2
            color: Qt.rgba(0, 0, 0, Style.t.mode === "light" ? 0.2 : 0.48)
        }

        Keys.onEscapePressed: event => {
            if (event.isAutoRepeat) return;
            Nav.holdKey(event.key, event.nativeScanCode);
            if (settings.canGoBack && Schema.subpages[settings.pageId]) settings.goBack();
            else settings.hide();
        }
        Keys.onUpPressed: settings.step(-1)
        Keys.onDownPressed: settings.step(1)
        Keys.onPressed: event => {
            if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_F) {
                search.forceActiveFocus();
                event.accepted = true;
            } else if ((event.modifiers & Qt.AltModifier) && event.key === Qt.Key_Left) {
                settings.goBack();
                event.accepted = true;
            } else if ((event.modifiers & Qt.AltModifier) && event.key === Qt.Key_Right) {
                settings.goForward();
                event.accepted = true;
            }
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onClicked: card.forceActiveFocus()
            onWheel: wheel => wheel.accepted = false
        }

        // Sidebar: Search Settings, Server card at top, then grouped pages.
        Rectangle {
            id: side
            width: 224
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
                height: 30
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
                    Keys.onEscapePressed: event => {
                        if (event.isAutoRepeat) return;
                        Nav.holdKey(event.key, event.nativeScanCode);
                        if (text) text = "";
                        else settings.hide();
                    }
                    Keys.onDownPressed: card.forceActiveFocus()
                    Text {
                        visible: !search.text
                        text: "Search Settings"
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

            Flickable {
                id: pageList
                anchors.top: searchBox.bottom
                anchors.topMargin: 12
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 10
                width: parent.width
                contentWidth: width
                contentHeight: pageColumn.height
                clip: true
                interactive: contentHeight > height
                boundsBehavior: Flickable.StopAtBounds
                onHeightChanged: Qt.callLater(settings.revealPage)

                Column {
                    id: pageColumn
                    x: 10
                    width: pageList.width - 20
                    spacing: 2

                    Repeater {
                        model: Schema.pages
                        delegate: Item {
                            id: wrap
                            required property var modelData
                            required property int index
                            readonly property bool newGroup: index > 0 && Schema.pages[index - 1].group !== modelData.group
                            readonly property bool chosen: !settings.query && settings.activeSidebarId === modelData.id
                            readonly property bool isServer: modelData.id === "server"
                            readonly property bool terminal: modelData.id === "terminal"
                            width: parent.width
                            height: (isServer ? 44 : 30) + (newGroup ? 10 : 0)

                            Rectangle {
                                id: entry
                                y: wrap.newGroup ? 10 : 0
                                width: parent.width
                                height: wrap.isServer ? 44 : 30
                                radius: Style.r(wrap.isServer ? 10 : 8)
                                color: wrap.chosen ? Style.t.containerActive
                                     : mouse.containsMouse ? Qt.alpha(Style.t.text, 0.05) : "transparent"
                                border.width: wrap.chosen ? 1 : 0
                                border.color: Qt.lighter(Style.t.containerActive, 1.35)

                                // Server header row uses the Little Arms mark + two-line status.
                                Image {
                                    id: serverMark
                                    visible: wrap.isServer
                                    x: 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 28
                                    height: 28
                                    fillMode: Image.PreserveAspectFit
                                    smooth: true
                                    mipmap: true
                                    sourceSize.width: Math.ceil(width * Screen.devicePixelRatio)
                                    sourceSize.height: Math.ceil(height * Screen.devicePixelRatio)
                                    source: Qt.resolvedUrl("../../../packaging/icons/little-arms-mark.svg")
                                }
                                Column {
                                    visible: wrap.isServer
                                    anchors.left: serverMark.right
                                    anchors.leftMargin: 9
                                    anchors.right: parent.right
                                    anchors.rightMargin: 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 1
                                    Text {
                                        text: "Server"
                                        color: Style.t.text
                                        font.family: Style.uiFont
                                        font.pixelSize: 13
                                        font.weight: Font.Medium
                                        renderType: Text.NativeRendering
                                    }
                                    Text {
                                        text: settings.serverStatusText
                                        color: Style.t.textSecondary
                                        font.family: Style.uiFont
                                        font.pixelSize: 11
                                        renderType: Text.NativeRendering
                                    }
                                }

                                // Standard colored icon tile for every other page.
                                Rectangle {
                                    id: tile
                                    visible: !wrap.isServer
                                    x: 7
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 20
                                    height: 20
                                    radius: Style.r(5)
                                    color: wrap.terminal ? (Style.t.mode === "light" ? Style.t.text : Qt.darker(Style.t.field, 1.3))
                                                         : Style.t.palette[wrap.modelData.tint]
                                    border.width: wrap.terminal ? 1 : 0
                                    border.color: Style.t.popoverBorder
                                    Icon {
                                        anchors.centerIn: parent
                                        name: wrap.modelData.icon
                                        size: 13
                                        stroke: 2
                                        color: wrap.terminal ? Style.t.palette[2]
                                                             : (Style.t.onPalette ? Style.t.onPalette[wrap.modelData.tint] : "#ffffff")
                                    }
                                }
                                Text {
                                    visible: !wrap.isServer
                                    anchors.left: tile.right
                                    anchors.leftMargin: 9
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: wrap.modelData.title
                                    color: wrap.chosen ? Style.t.text : Qt.alpha(Style.t.text, 0.86)
                                    font.family: Style.uiFont
                                    font.pixelSize: 13
                                    font.weight: wrap.chosen ? Font.Medium : Font.Normal
                                    renderType: Text.NativeRendering
                                }
                                MouseArea {
                                    id: mouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: settings.go(wrap.modelData.id)
                                }
                            }
                        }
                    }
                }
            }
        }

        // Right-hand pane: top bar (< > Title Close) + scrollable page.
        Item {
            id: content
            anchors.left: side.right
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            clip: true

            Item {
                id: topHeader
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                height: 48
                z: 2

                Row {
                    id: navButtons
                    x: 20
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2
                    Rectangle {
                        width: 56
                        height: 26
                        radius: Style.capsule(26)
                        color: Style.t.container
                        border.width: 1
                        border.color: Style.t.cardBorder
                        Row {
                            anchors.fill: parent
                            Item {
                                width: 28; height: 26
                                opacity: settings.canGoBack ? 1 : 0.35
                                Icon { anchors.centerIn: parent; name: "chevron-left"; size: 14; color: Style.t.text }
                                MouseArea { anchors.fill: parent; enabled: settings.canGoBack; onClicked: settings.goBack() }
                            }
                            Item {
                                width: 28; height: 26
                                opacity: settings.canGoForward ? 1 : 0.35
                                Icon { anchors.centerIn: parent; name: "chevron-right"; size: 14; color: Style.t.text }
                                MouseArea { anchors.fill: parent; enabled: settings.canGoForward; onClicked: settings.goForward() }
                            }
                        }
                    }
                }

                Text {
                    anchors.left: navButtons.right
                    anchors.leftMargin: 14
                    anchors.right: closeBtn.left
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    elide: Text.ElideRight
                    text: settings.query ? "Results" : (settings.pageInfo ? settings.pageInfo.title : "")
                    color: Style.t.text
                    font.family: Style.uiFont
                    font.pixelSize: 15
                    font.weight: Font.DemiBold
                    renderType: Text.NativeRendering
                }

                IconButton {
                    id: closeBtn
                    anchors.right: parent.right
                    anchors.rightMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    icon: "x"
                    onClicked: settings.hide()
                }

                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 1
                    color: Style.t.cardBorder
                    opacity: 0.6
                }
            }

            Item {
                anchors.top: topHeader.bottom
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                clip: true

                SettingsPage {
                    anchors.fill: parent
                    visible: !!settings.query || !settings.pageInfo || !settings.pageInfo.file
                    pageId: settings.pageId
                    query: settings.query
                    onNavigate: p => settings.go(p)
                }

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
            }
        }
    }
}
