import QtQuick
import QtQuick.Effects
import LittleArms
import "Actions.js" as Actions

// The command palette: a floating card with a search field, grouped
// results, the selected row filled with the accent, and keycap hints.
// Pages reuse the same card (sessions list, rename prompts).
Item {
    id: cmd
    property bool open: false
    property string page: ""
    property var sessions: []
    property string currentSessionId: ""
    property string currentTabLabel: ""
    property string currentSessionLabel: ""
    signal closed()

    readonly property var t: JSON.parse(Theme.tokensJson)
    readonly property bool inputPage: page === "rename-session" || page === "rename-tab"
    readonly property color onAccent: {
        const c = t.accent ? Qt.color(t.accent) : Qt.color("#4f8cff");
        const lum = 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b;
        return lum > 0.62 ? t.darkerBackground : "#ffffff";
    }

    visible: opacity > 0.01
    opacity: open ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: cmd.t.reduceMotion ? 0 : 110; easing.type: Easing.OutCubic } }

    function show(p) {
        page = p || "";
        query.text = page === "rename-session" ? currentSessionLabel : page === "rename-tab" ? currentTabLabel : "";
        query.selectAll();
        open = true;
        rebuild();
        query.forceActiveFocus();
    }
    function hide() {
        open = false;
        closed();
    }
    function toggle() { open ? hide() : show(""); }

    function rebuild() {
        results.clear();
        if (inputPage) return;
        const q = query.text;
        let rows = [];
        if (page === "sessions") {
            for (const s of sessions) {
                const title = s.label || "untitled";
                const m = Actions.match(q, title);
                if (!m) continue;
                rows.push({ kind: "session", name: s.session_id, title: title, html: Actions.highlight(title, m.indices),
                            category: "Sessions", keys: s.session_id === currentSessionId ? "current" : "",
                            page: "", score: m.score });
            }
        } else {
            for (const a of Actions.list) {
                const m = Actions.match(q, a.title) || Actions.match(q, a.name);
                if (!m) continue;
                const titleMatch = Actions.match(q, a.title);
                rows.push({ kind: "action", name: a.name, title: a.title,
                            html: titleMatch ? Actions.highlight(a.title, titleMatch.indices) : a.title,
                            category: q ? "Commands" : a.category, keys: a.keys || "", page: a.page || "",
                            score: m.score });
            }
        }
        if (q) rows.sort((a, b) => b.score - a.score);
        for (const r of rows) results.append(r);
        list.currentIndex = results.count > 0 ? 0 : -1;
    }

    function activate(index) {
        if (inputPage) {
            const name = page === "rename-session" ? "session.rename" : "client.tab.rename";
            Workspace.runAction(name, JSON.stringify({ label: query.text }));
            hide();
            return;
        }
        if (index < 0 || index >= results.count) return;
        const row = results.get(index);
        if (row.kind === "session") {
            Workspace.switchSession(row.name);
            hide();
        } else if (row.page) {
            show(row.page);
        } else {
            hide();
            cmd.runAction(row.name);
        }
    }
    signal runAction(string name)

    ListModel { id: results }

    // Backdrop: a light dim, click to dismiss.
    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: 0.16
        MouseArea { anchors.fill: parent; onClicked: cmd.hide() }
    }

    Rectangle {
        id: card
        width: Math.min(580, cmd.width - 80)
        height: column.implicitHeight
        anchors.horizontalCenter: parent.horizontalCenter
        y: 64
        radius: cmd.t.radius
        color: cmd.t.lighterBackground
        border.width: 1
        border.color: Qt.alpha(cmd.t.foreground, 0.1)
        scale: cmd.open ? 1 : 0.97
        Behavior on scale { NumberAnimation { duration: cmd.t.reduceMotion ? 0 : 140; easing.type: Easing.OutCubic } }

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: "#000000"
            shadowOpacity: 0.45
            shadowBlur: 0.9
            shadowVerticalOffset: 10
        }

        MouseArea { anchors.fill: parent } // keep clicks off the backdrop

        Column {
            id: column
            width: parent.width

            // Search field
            Item {
                width: parent.width
                height: 52
                Icon {
                    id: searchIcon
                    name: cmd.inputPage ? "chevron-right" : "search"
                    size: 18
                    color: Qt.alpha(cmd.t.foreground, 0.6)
                    anchors.left: parent.left
                    anchors.leftMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                }
                TextInput {
                    id: query
                    anchors.left: searchIcon.right
                    anchors.leftMargin: 12
                    anchors.right: clear.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    color: cmd.t.brightForeground
                    selectionColor: Qt.alpha(cmd.t.accent, 0.45)
                    selectedTextColor: cmd.t.brightForeground
                    font.family: cmd.t.uiFont
                    font.pixelSize: 17
                    renderType: Text.NativeRendering
                    clip: true
                    onTextChanged: cmd.rebuild()

                    Text {
                        visible: !query.text
                        text: cmd.page === "sessions" ? "Switch to a session…"
                            : cmd.page === "rename-session" ? "Session name"
                            : cmd.page === "rename-tab" ? "Tab name"
                            : "Search commands…"
                        color: Qt.alpha(cmd.t.foreground, 0.4)
                        font: query.font
                        renderType: Text.NativeRendering
                    }

                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Down || (event.key === Qt.Key_N && event.modifiers & Qt.ControlModifier)) {
                            list.incrementCurrentIndex(); event.accepted = true;
                        } else if (event.key === Qt.Key_Up || (event.key === Qt.Key_P && event.modifiers & Qt.ControlModifier)) {
                            list.decrementCurrentIndex(); event.accepted = true;
                        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            cmd.activate(list.currentIndex); event.accepted = true;
                        } else if (event.key === Qt.Key_Escape) {
                            if (cmd.page) cmd.show(""); else cmd.hide();
                            event.accepted = true;
                        }
                    }
                }
                Rectangle {
                    id: clear
                    visible: query.text.length > 0
                    width: 18
                    height: 18
                    radius: 9
                    color: Qt.alpha(cmd.t.foreground, 0.28)
                    anchors.right: parent.right
                    anchors.rightMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    Icon { anchors.centerIn: parent; name: "x"; size: 11; stroke: 3; color: cmd.t.lighterBackground }
                    MouseArea { anchors.fill: parent; onClicked: query.text = "" }
                }
            }

            Rectangle { width: parent.width; height: 1; color: Qt.alpha(cmd.t.foreground, 0.07) }

            ListView {
                id: list
                visible: !cmd.inputPage
                width: parent.width
                height: visible ? Math.min(contentHeight + 12, 390) : 0
                clip: true
                model: results
                topMargin: 6
                bottomMargin: 6
                boundsBehavior: Flickable.StopAtBounds
                highlightMoveDuration: 0
                section.property: "category"
                section.delegate: Item {
                    required property string section
                    width: list.width
                    height: 28
                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 18
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 5
                        text: parent.section
                        color: Qt.alpha(cmd.t.foreground, 0.45)
                        font.family: cmd.t.uiFont
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        renderType: Text.NativeRendering
                    }
                }
                delegate: Item {
                    id: row
                    required property int index
                    required property string html
                    required property string keys
                    required property string page
                    readonly property bool selected: ListView.isCurrentItem
                    width: list.width
                    height: 34

                    Rectangle {
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        radius: Math.min(cmd.t.radius, height / 2)
                        color: row.selected ? cmd.t.accent : rowMouse.containsMouse ? Qt.alpha(cmd.t.foreground, 0.05) : "transparent"
                    }
                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 18
                        anchors.right: shortcut.left
                        anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        text: row.html
                        textFormat: Text.StyledText
                        elide: Text.ElideRight
                        color: row.selected ? cmd.onAccent : cmd.t.foreground
                        font.family: cmd.t.uiFont
                        font.pixelSize: 14
                        renderType: Text.NativeRendering
                    }
                    Row {
                        id: shortcut
                        anchors.right: parent.right
                        anchors.rightMargin: 18
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6
                        Repeater {
                            model: row.keys && row.keys !== "current" ? row.keys.split(" ") : []
                            delegate: Text {
                                required property string modelData
                                text: modelData.split("+").join(" ")
                                color: row.selected ? Qt.alpha(cmd.onAccent, 0.75) : Qt.alpha(cmd.t.foreground, 0.4)
                                font.family: cmd.t.uiFont
                                font.pixelSize: 12
                                renderType: Text.NativeRendering
                            }
                        }
                        Text {
                            visible: row.keys === "current"
                            text: "current"
                            color: row.selected ? Qt.alpha(cmd.onAccent, 0.75) : Qt.alpha(cmd.t.foreground, 0.4)
                            font.family: cmd.t.uiFont
                            font.pixelSize: 12
                        }
                        Icon {
                            visible: row.page.length > 0
                            name: "chevron-right"
                            size: 15
                            color: row.selected ? cmd.onAccent : Qt.alpha(cmd.t.foreground, 0.5)
                        }
                    }
                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: cmd.activate(row.index)
                    }
                }
            }

            Rectangle { width: parent.width; height: 1; color: Qt.alpha(cmd.t.foreground, 0.07) }

            // Footer hints
            Item {
                width: parent.width
                height: 36
                Row {
                    anchors.right: parent.right
                    anchors.rightMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 14
                    Repeater {
                        model: cmd.inputPage ? [["Save", "↩"], ["Back", "esc"]]
                             : [[cmd.page ? "Open" : "Run", "↩"], ["Move", "↑↓"], [cmd.page ? "Back" : "Close", "esc"]]
                        delegate: Row {
                            required property var modelData
                            spacing: 6
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData[0]
                                color: Qt.alpha(cmd.t.foreground, 0.5)
                                font.family: cmd.t.uiFont
                                font.pixelSize: 12
                                renderType: Text.NativeRendering
                            }
                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: Math.max(20, cap.implicitWidth + 10)
                                height: 20
                                radius: Math.min(cmd.t.radius, 5)
                                color: "transparent"
                                border.width: 1
                                border.color: Qt.alpha(cmd.t.foreground, 0.18)
                                Text {
                                    id: cap
                                    anchors.centerIn: parent
                                    text: modelData[1]
                                    color: Qt.alpha(cmd.t.foreground, 0.6)
                                    font.family: cmd.t.uiFont
                                    font.pixelSize: 11
                                    renderType: Text.NativeRendering
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
