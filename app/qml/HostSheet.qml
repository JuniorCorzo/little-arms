import QtQuick
import QtQuick.Effects
import LittleArms

// Add or edit a remote host: an address in any form `rex -S` takes, a name,
// and a connection check before it's saved to the local server's host list.
Item {
    id: sheet
    property bool open: false
    property var record: null          // the host being edited, or null to add
    signal closed()

    readonly property bool editing: !!(record && record.id)
    property string checkState: ""     // "", checking, ok, failed
    property string checkText: ""
    property string probedHostId: ""
    property string saveError: ""
    property bool saving: false

    visible: opacity > 0.01
    opacity: open ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Style.ms(100); easing.type: Easing.OutCubic } }

    function show(rec) {
        record = rec || null;
        const r = record && record.record ? record.record : record;
        nameField.text = r && r.label ? r.label : "";
        addressField.text = r && r.endpoints && r.endpoints.length ? r.endpoints[0] : "";
        checkState = "";
        checkText = "";
        probedHostId = "";
        saveError = "";
        saving = false;
        form.contentY = 0;
        open = true;
        (editing ? nameField : addressField).input.forceActiveFocus();
    }
    function hide() { open = false; closed(); }
    function revealResult() {
        if (!checkResult.visible || form.contentHeight <= form.height) return;
        form.contentY = Math.max(0, form.contentHeight - form.height);
    }
    onCheckStateChanged: if (checkState) Qt.callLater(revealResult)
    onCheckTextChanged: if (checkText) Qt.callLater(revealResult)
    onSaveErrorChanged: if (saveError) Qt.callLater(revealResult)

    // A name from the address when none is given: the host part, short.
    function guessName(address) {
        // A socket path: its file name, or its folder's when the file is the
        // usual server.sock or rex.sock.
        const path = address.trim().replace(/^unix:\/\//, "");
        if (path.startsWith("/")) {
            const parts = path.split("/").filter(p => p);
            const file = (parts.pop() || "").replace(/\.sock$/, "");
            return (file === "server" || file === "rex") && parts.length ? parts.pop() : (file || "socket");
        }
        let a = address.trim().replace(/^[a-z]+:\/\//, "").replace(/^[^@/]*@/, "");
        a = a.split("/")[0].replace(/^\[|\](:\d+)?$/g, "").replace(/:\d+$/, "");
        if (/^\d+\.\d+\.\d+\.\d+$/.test(a)) return a;
        return a.split(".")[0] || a;
    }

    // Plain HTTP to a public address lets anyone in, as Rex warns.
    readonly property bool looksOpen: {
        const a = addressField.text.trim();
        if (!/^http:\/\//i.test(a) && !/^(\[[^\]]+\]|[^/:]+):\d+$/.test(a)) return false;
        const authority = a.replace(/^http:\/\//i, "").replace(/^[^@/]*@/, "").split("/")[0].toLowerCase();
        if (authority.startsWith("[")) {
            const end = authority.indexOf("]");
            const raw = (end > 0 ? authority.slice(1, end) : authority.slice(1)).split("%")[0];
            // IPv6 loopback (::1 / ::ffff:127.*), unique-local (fc00::/7, incl. Tailscale), and link-local (fe80::/10).
            return raw !== "::1"
                && !/^(0+:){7}0*1$/.test(raw)
                && !/^::ffff:127\./.test(raw)
                && !/^f[cd][0-9a-f]{2}:/.test(raw)
                && !/^fe[89ab][0-9a-f]:/.test(raw);
        }
        const host = authority.split(":")[0];
        return !/^(localhost|127\.|10\.|192\.168\.|172\.(1[6-9]|2\d|3[01])\.|100\.(6[4-9]|[7-9]\d|1[01]\d|12[0-7])\.)/.test(host)
            && !/\.(localhost|ts\.net|local)$/.test(host);
    }

    function check() {
        const address = addressField.text.trim();
        if (!address) return;
        checkState = "checking";
        checkText = "Reaching " + address + "…";
        Remote.probe(address, (ok, result) => {
            if (addressField.text.trim() !== address) return;
            if (ok) {
                checkState = "ok";
                const st = result.status || {};
                probedHostId = st.host_id || "";
                const same = probedHostId && Remote.localHost && Remote.localHost.status
                             && Remote.localHost.status.host_id === probedHostId;
                checkText = same ? "That’s this computer’s own server."
                                 : "Connected through " + result.endpoint
                                   + (st.session_count !== undefined ? " · " + st.session_count + (st.session_count === 1 ? " session" : " sessions") : "");
            } else {
                checkState = "failed";
                checkText = Remote.errorText(result);
            }
        });
    }

    function save() {
        const address = addressField.text.trim();
        if (!address || saving) return;
        const label = nameField.text.trim() || guessName(address);
        saving = true;
        saveError = "";
        Remote.saveHost(record && record.record ? record.record : null, label, address, probedHostId, (ok, result) => {
            saving = false;
            if (ok) hide();
            else saveError = Remote.errorText(result);
        });
    }

    component FieldLabel: Text {
        color: Style.t.textSecondary
        font.family: Style.uiFont
        font.pixelSize: 12
        font.weight: Font.DemiBold
        renderType: Text.NativeRendering
    }
    component Field: Rectangle {
        id: fieldBox
        property alias input: input
        property alias text: input.text
        property string placeholder: ""
        signal accepted()
            height: 32
        radius: Style.r(8)
        color: Style.t.field
        border.width: input.activeFocus ? 1 : 0
        border.color: Qt.alpha(Style.t.accent, 0.8)
        TextInput {
            id: input
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            verticalAlignment: TextInput.AlignVCenter
            color: Style.t.text
            selectionColor: Qt.alpha(Style.t.accent, 0.5)
            selectedTextColor: Style.t.text
            font.family: Style.uiFont
            font.pixelSize: 13
            clip: true
            onAccepted: fieldBox.accepted()
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: !input.text
                text: fieldBox.placeholder
                color: Style.t.textPlaceholder
                font: input.font
                elide: Text.ElideRight
                width: parent.width
            }
        }
    }

    component SheetButton: Rectangle {
        id: btn
        property string text: ""
        property bool primary: false
        property bool enabledButton: true
        signal clicked()
        width: label.implicitWidth + 28
        height: 30
        radius: Style.capsule(30)
        opacity: enabledButton ? 1 : 0.45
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
            enabled: btn.enabledButton
            onClicked: btn.clicked()
        }
    }

    // Clicking outside dismisses.
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons
        onClicked: mouse => { if (mouse.button === Qt.LeftButton) sheet.hide(); }
        onWheel: wheel => wheel.accepted = true }

    Rectangle {
        id: card
        width: 400
        // Never taller than the window: the form scrolls inside instead.
        height: Math.min(column.implicitHeight + 16 + 12 + footer.height + 16, sheet.height - 24)
        x: (sheet.width - width) / 2
        y: Math.max(Math.min(40, (sheet.height - height) / 2), (sheet.height - height) / 3)
        radius: Style.r(14)
        color: Style.t.container
        border.width: 1
        border.color: Style.t.popoverBorder
        scale: sheet.open ? 1 : 0.98
        Behavior on scale { NumberAnimation { duration: Style.ms(120); easing.type: Easing.OutCubic } }
        // No layer effects under the software renderer, which can't draw them
        // (the card would vanish); it goes without its shadow instead.
        layer.enabled: GraphicsInfo.api !== GraphicsInfo.Software
        layer.effect: MultiEffect { shadowEnabled: true; shadowOpacity: 0.45; shadowBlur: 0.8; shadowVerticalOffset: 8 }

        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
        Keys.onEscapePressed: sheet.hide()

        // The form scrolls when the window is too short for it; the buttons
        // stay put below it.
        Flickable {
            id: form
            x: 16
            y: 16
            width: parent.width - 32
            height: parent.height - 16 - 12 - footer.height - 16
            contentHeight: column.implicitHeight
            clip: true
            interactive: contentHeight > height
            boundsBehavior: Flickable.StopAtBounds
            onContentHeightChanged: if (sheet.checkState || sheet.saveError) Qt.callLater(sheet.revealResult)
            onHeightChanged: if (sheet.checkState || sheet.saveError) Qt.callLater(sheet.revealResult)
        Column {
            id: column
            width: form.width
            spacing: 12

            Row {
                spacing: 10
                Rectangle {
                    width: 30; height: 30; radius: Style.r(8)
                    color: Style.t.field
                    Icon { anchors.centerIn: parent; name: "server"; size: 16; color: Style.t.text }
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    Text {
                        text: sheet.editing ? "Edit Remote Host" : "Add Remote Host"
                        color: Style.t.text
                        font.family: Style.uiFont
                        font.pixelSize: 15
                        font.weight: Font.DemiBold
                        renderType: Text.NativeRendering
                    }
                    Text {
                        text: "Connect to a Rex server on another machine."
                        color: Style.t.textSecondary
                        font.family: Style.uiFont
                        font.pixelSize: 12
                        renderType: Text.NativeRendering
                    }
                }
            }

            Column {
                width: parent.width
                spacing: 5
                FieldLabel { text: "Address" }
                Field {
                    id: addressField
                    width: parent.width
                    placeholder: "studio.tail1234.ts.net, ssh://me@box, host:7297"
                    onTextChanged: { sheet.checkState = ""; sheet.checkText = ""; sheet.probedHostId = ""; sheet.saveError = ""; }
                    onAccepted: sheet.checkState === "ok" ? sheet.save() : sheet.check()
                    KeyNavigation.tab: nameField.input
                }
                Text {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    text: "Enter an HTTP or HTTPS URL, an ssh:// address, a bare hostname and port, or an absolute socket path."
                    color: Style.t.textSecondary
                    font.family: Style.uiFont
                    font.pixelSize: 11
                    renderType: Text.NativeRendering
                }
            }

            Column {
                width: parent.width
                spacing: 5
                FieldLabel { text: "Name" }
                Field {
                    id: nameField
                    width: parent.width
                    placeholder: addressField.text.trim() ? sheet.guessName(addressField.text) : "studio"
                    onAccepted: sheet.save()
                    KeyNavigation.tab: addressField.input
                }
            }

            // Warning for a listener anyone can reach.
            Rectangle {
                visible: sheet.looksOpen
                width: parent.width
                height: visible ? warn.implicitHeight + 16 : 0
                radius: Style.r(8)
                color: Qt.alpha("#e0a030", 0.12)
                border.width: 1
                border.color: Qt.alpha("#e0a030", 0.35)
                Row {
                    id: warn
                    x: 10; y: 8
                    width: parent.width - 20
                    spacing: 8
                    Icon { name: "triangle-alert"; size: 15; color: "#e0a030" }
                    Text {
                        width: parent.width - 23
                        wrapMode: Text.Wrap
                        text: "<b>Looks Open to the Internet.</b> Plain HTTP on a public address lets anyone who reaches it control this server. Prefer Tailscale or ssh://."
                        textFormat: Text.StyledText
                        color: Style.t.text
                        font.family: Style.uiFont
                        font.pixelSize: 12
                        renderType: Text.NativeRendering
                    }
                }
            }

            // Connection check result.
            Row {
                id: checkResult
                visible: sheet.checkState !== "" || sheet.saveError !== ""
                width: parent.width
                spacing: 7
                onImplicitHeightChanged: if (visible) Qt.callLater(sheet.revealResult)
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 8; height: 8; radius: 4
                    color: sheet.saveError || sheet.checkState === "failed" ? "#e5534b"
                         : sheet.checkState === "ok" ? "#3fb950" : Style.t.textTertiary
                }
                Text {
                    width: parent.width - 15
                    wrapMode: Text.Wrap
                    text: sheet.saveError || sheet.checkText
                    textFormat: Text.PlainText
                    color: Style.t.textSecondary
                    font.family: Style.uiFont
                    font.pixelSize: 12
                    renderType: Text.NativeRendering
                }
            }

        }
        }
        Item {
            id: footer
            x: 16
            width: parent.width - 32
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 16
            height: 30
            SheetButton {
                text: sheet.checkState === "checking" ? "Checking…" : "Test Connection"
                enabledButton: addressField.text.trim() !== "" && sheet.checkState !== "checking"
                onClicked: sheet.check()
            }
            Row {
                anchors.right: parent.right
                spacing: 8
                SheetButton { text: "Cancel"; onClicked: sheet.hide() }
                SheetButton {
                    text: sheet.saving ? "Saving…" : sheet.editing ? "Save" : "Add Host"
                    primary: true
                    enabledButton: addressField.text.trim() !== "" && !sheet.saving
                    onClicked: sheet.save()
                }
            }
        }
    }
}
