import QtQuick
import LittleArms

// Settings > Server: the local Rex server and built-in Tailscale, after
// Rex for Mac's Rex Server, Remote Address and Tailscale sections.
Item {
    id: page
    property bool showTitle: true
    implicitWidth: 560
    implicitHeight: content.implicitHeight + 48

    readonly property var host: Remote.localHost
    readonly property var status: host && host.status ? host.status : ({})
    readonly property var ts: Remote.tailscale
    readonly property string tsState: ts ? ts.state || "starting" : ""
    readonly property bool tsOn: !!ts && tsState !== "disabled"
    property var version: null
    property string busy: ""
    property string error: ""

    function refreshVersion() {
        if (!host || host.state !== "online") return;
        Remote.request("local", "server.version", {}, (ok, result) => { if (ok) page.version = result; });
    }
    Component.onCompleted: refreshVersion()
    onHostChanged: if (!version) refreshVersion()

    function since(iso) {
        if (!iso) return "";
        const secs = Math.max(0, (Date.now() - Date.parse(iso)) / 1000);
        if (secs < 90) return "just now";
        const mins = Math.round(secs / 60);
        if (mins < 90) return mins + " minutes";
        const hours = Math.round(mins / 60);
        if (hours < 36) return hours + " hours";
        return Math.round(hours / 24) + " days";
    }

    function tsCall(method, params, label) {
        busy = label;
        error = "";
        Remote.tailscaleCall(method, params, (ok, result) => {
            busy = "";
            if (!ok) error = Remote.errorText(result);
        });
    }

    function tsSummary() {
        if (!ts) return "";
        switch (tsState) {
        case "disabled": return "Off";
        case "starting": return "Starting…";
        case "needs_login": return Remote.signingIn ? "Finish signing in in your browser" : "Needs sign-in";
        case "needs_machine_approval": return "Waiting for a tailnet admin to approve this device";
        case "running":
            return ts.https && ts.https.state === "available" ? "Serving on your tailnet" : "Connected, waiting for its HTTPS certificate";
        }
        return tsState;
    }

    // Building blocks, in Rex's settings style: titled groups of rows on a card.
    component SectionTitle: Text {
        color: Style.t.text
        font.family: Style.uiFont
        font.pixelSize: 13
        font.weight: Font.DemiBold
        renderType: Text.NativeRendering
        topPadding: 10
    }
    component Card: Rectangle {
        default property alias rows: rowsColumn.children
        width: parent ? parent.width : 0
        height: rowsColumn.implicitHeight
        radius: Style.r(10)
        color: Style.t.container
        border.width: 1
        border.color: Style.t.cardBorder
        Column { id: rowsColumn; width: parent.width }
    }
    component SettingRow: Item {
        id: srow
        property string title: ""
        property string detail: ""
        // Why the row's last action failed, in red under the detail.
        property string problem: ""
        property bool divider: true
        default property alias trailing: trailingRow.children
        width: parent ? parent.width : 0
        // Too narrow for the text beside its control (at least 120 px of
        // it): the control goes under the text instead.
        readonly property bool stacked: width - 14 - 12 - 12 - trailingRow.implicitWidth < 120
        height: stacked ? texts.implicitHeight + 12 + trailingRow.implicitHeight + 18
                        : Math.max(44, texts.implicitHeight + 18)
        Column {
            id: texts
            x: 14
            width: srow.stacked ? srow.width - 14 - 12 : srow.width - 14 - 12 - 12 - trailingRow.implicitWidth
            y: srow.stacked ? 9 : (srow.height - implicitHeight) / 2
            spacing: 2
            Text {
                width: parent.width
                text: srow.title
                textFormat: Text.PlainText
                color: Style.t.text
                elide: Text.ElideRight
                font.family: Style.uiFont
                font.pixelSize: 13
                renderType: Text.NativeRendering
            }
            Text {
                visible: !!srow.detail
                width: parent.width
                text: srow.detail
                wrapMode: Text.WordWrap
                color: Style.t.textSecondary
                font.family: Style.uiFont
                font.pixelSize: 12
                renderType: Text.NativeRendering
            }
            Text {
                visible: !!srow.problem
                width: parent.width
                text: srow.problem
                textFormat: Text.PlainText
                wrapMode: Text.WordWrap
                color: Style.t.palette[1]
                font.family: Style.uiFont
                font.pixelSize: 12
                renderType: Text.NativeRendering
            }
        }
        Row {
            id: trailingRow
            x: srow.stacked ? 14 : srow.width - 12 - implicitWidth
            y: srow.stacked ? texts.y + texts.implicitHeight + 8 : (srow.height - implicitHeight) / 2
            spacing: 8
        }
        Rectangle {
            visible: srow.divider
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.leftMargin: 14
            anchors.right: parent.right
            height: 1
            color: Style.t.divider
            opacity: 0.45
        }
    }
    component Pill: Rectangle {
        id: pill
        property string text: ""
        property string icon: ""
        property bool primary: false
        property bool enabledButton: true
        signal clicked()
        width: pillRow.implicitWidth + 22
        height: 26
        radius: Style.capsule(26)
        opacity: enabledButton ? 1 : 0.45
        color: primary ? Style.t.accent : pillMouse.containsMouse ? Style.t.containerActive : Style.t.field
        Row {
            id: pillRow
            anchors.centerIn: parent
            spacing: 5
            Icon { visible: !!pill.icon; name: pill.icon; size: 13; color: pill.primary ? Style.t.onAccent : Style.t.text
                   anchors.verticalCenter: parent.verticalCenter }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: pill.text
                color: pill.primary ? Style.t.onAccent : Style.t.text
                font.family: Style.uiFont
                font.pixelSize: 12
                renderType: Text.NativeRendering
            }
        }
        MouseArea { id: pillMouse; anchors.fill: parent; hoverEnabled: true; enabled: pill.enabledButton; onClicked: pill.clicked() }
    }
    component Toggle: Rectangle {
        id: toggle
        property bool checked: false
        property bool enabledToggle: true
        signal toggled()
        width: 36
        height: 20
        radius: 10
        opacity: enabledToggle ? 1 : 0.45
        color: checked ? Style.t.accent : Style.t.field
        border.width: checked ? 0 : 1
        border.color: Style.t.cardBorder
        Rectangle {
            width: 16; height: 16; radius: 8
            y: 2
            x: toggle.checked ? toggle.width - width - 2 : 2
            color: toggle.checked ? Style.t.onAccent : Style.t.textSecondary
            Behavior on x { NumberAnimation { duration: Style.ms(120); easing.type: Easing.OutCubic } }
        }
        MouseArea { anchors.fill: parent; enabled: toggle.enabledToggle; onClicked: toggle.toggled() }
    }
    component Dot: Rectangle {
        property string tone: "off"   // ok, warn, bad, off
        width: 8; height: 8; radius: 4
        color: tone === "ok" ? "#3fb950" : tone === "warn" ? "#e0a030" : tone === "bad" ? "#e5534b" : Style.t.textTertiary
    }
    Flickable {
        anchors.fill: parent
        contentHeight: content.implicitHeight + 48
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: content
            x: 24
            y: 24
            width: Math.min(page.width - 48, 620)
            spacing: 8

            Text {
                visible: page.showTitle
                text: "Server"
                color: Style.t.text
                font.family: Style.uiFont
                font.pixelSize: 20
                font.weight: Font.DemiBold
                renderType: Text.NativeRendering
            }

            SectionTitle { text: "Rex Server" }
            Card {
                SettingRow {
                    title: !page.host ? "Not connected"
                         : page.host.state === "online" ? "Running"
                         : Remote.stateLabel(page.host)
                    detail: {
                        const bits = [];
                        if (page.status.started_at) {
                            const up = page.since(page.status.started_at);
                            bits.push(up === "just now" ? "Started just now" : "Up " + up);
                        }
                        if (page.version && page.version.rex_version) bits.push("Rex " + page.version.rex_version);
                        if (page.status.api_revision) bits.push("API " + page.status.api_revision);
                        if (page.status.pid) bits.push("pid " + page.status.pid);
                        if (page.status.session_count !== undefined) bits.push(page.status.session_count + (page.status.session_count === 1 ? " session" : " sessions"));
                        return bits.join(" · ") + (page.host && page.host.error && page.host.state !== "online" ? "\n" + page.host.error : "");
                    }
                    Dot { anchors.verticalCenter: parent.verticalCenter
                          tone: !page.host ? "off" : page.host.state === "online" ? "ok" : page.host.state === "offline" ? "bad" : "warn" }
                    Pill { visible: !!page.host && page.host.state !== "online"; text: "Retry"; icon: "refresh-cw"
                           onClicked: Workspace.retryHost("local") }
                }
                SettingRow {
                    title: "Endpoint"
                    detail: page.host && page.host.endpoint ? page.host.endpoint : ""
                    divider: page.status.exit_empty === true
                    Pill { text: "Copy"; icon: "copy"; enabledButton: !!(page.host && page.host.endpoint)
                           onClicked: clip.put("unix://" + page.host.endpoint) }
                }
                SettingRow {
                    visible: page.status.exit_empty === true
                    divider: false
                    title: "Stops when it’s empty"
                    detail: "This server was started on demand and stops about 10 seconds after its last session and connection close. Run rex server install to keep one running."
                }
            }

            SectionTitle { text: "Tailscale"; visible: !!page.ts }
            Text {
                visible: !page.ts && !!page.host && page.host.state === "online"
                width: parent.width
                wrapMode: Text.WordWrap
                text: "This server can’t run built-in Tailscale."
                color: Style.t.textSecondary
                font.family: Style.uiFont
                font.pixelSize: 12
                topPadding: 10
            }
            Card {
                visible: !!page.ts
                SettingRow {
                    title: "Serve over Tailscale"
                    detail: page.tsSummary() + (page.ts && page.ts.error ? "\n" + page.ts.error : "")
                    Toggle {
                        anchors.verticalCenter: parent.verticalCenter
                        checked: page.tsOn
                        enabledToggle: !page.busy
                        onToggled: page.tsOn ? page.tsCall("server.tailscale.disable", {}, "disable")
                                             : page.tsCall("server.tailscale.enable",
                                                           { allow_tailnet_members: false,
                                                             hostname: hostnameField.text.trim() || Workspace.defaultTailscaleHostname || undefined }, "enable")
                    }
                }
                SettingRow {
                    visible: page.tsOn && page.tsState === "needs_login"
                    title: "Sign in to Tailscale"
                    detail: Remote.signingIn ? "Finish the process in your browser." : "Open Tailscale in your browser to add this server to your tailnet."
                    problem: Remote.tailscaleError
                    Pill { text: page.ts && page.ts.auth_url ? "Open Browser" : "Sign In…"; icon: "external-link"; primary: true
                           onClicked: page.ts && page.ts.auth_url ? Qt.openUrlExternally(page.ts.auth_url) : Remote.tailscaleSignIn() }
                }
                SettingRow {
                    visible: !!page.ts && !!page.ts.https && !!page.ts.https.url
                    title: "Remote Address"
                    detail: page.ts && page.ts.https ? (page.ts.https.url || "") : ""
                    Pill { text: "Copy"; icon: "copy"; onClicked: clip.put(page.ts.https.url) }
                }
                SettingRow {
                    title: "Preferred Hostname"
                    detail: page.ts && page.ts.dns_name ? "Assigned " + page.ts.dns_name : "The device name to ask for. The tailnet may assign another."
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 150; height: 26
                        radius: Style.r(7)
                        color: Style.t.field
                        TextInput {
                            id: hostnameField
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            verticalAlignment: TextInput.AlignVCenter
                            color: Style.t.text
                            font.family: Style.uiFont
                            font.pixelSize: 12
                            clip: true
                            validator: RegularExpressionValidator { regularExpression: /[A-Za-z0-9-]{0,63}/ }
                            text: page.ts && page.ts.dns_name ? page.ts.dns_name.split(".")[0] : ""
                            onAccepted: if (page.tsOn && text) page.tsCall("server.tailscale.rename", { hostname: text }, "rename")
                            Text { visible: !hostnameField.text; width: parent.width; elide: Text.ElideRight
                                   text: Workspace.defaultTailscaleHostname || "rex"; color: Style.t.textPlaceholder; font: hostnameField.font
                                   anchors.verticalCenter: parent.verticalCenter }
                        }
                    }
                }
                SettingRow {
                    title: "Limit access to your Tailscale account"
                    detail: page.ts && page.ts.allow_tailnet_members ? "Anyone your tailnet’s access rules allow can connect."
                                                                     : "Only the Tailscale user who signed this device in can connect."
                    Toggle {
                        anchors.verticalCenter: parent.verticalCenter
                        checked: !(page.ts && page.ts.allow_tailnet_members)
                        enabledToggle: page.tsOn && !page.busy
                        onToggled: page.tsCall("server.tailscale.enable", { allow_tailnet_members: checked }, "access")
                    }
                }
                SettingRow {
                    visible: !!page.ts && !!page.ts.tags && page.ts.tags.length > 0
                    title: "Tags"
                    detail: page.ts && page.ts.tags ? page.ts.tags.join(", ") + " · Sign out and back in to change them." : ""
                }
                SettingRow {
                    visible: !!page.ts && !!page.ts.control_url
                    title: "Control Server"
                    detail: page.ts ? (page.ts.control_url || "") : ""
                }
                SettingRow {
                    visible: !!page.ts && !!page.ts.account
                    divider: false
                    title: "Account"
                    detail: page.ts && page.ts.account ? page.ts.account.login_name + (page.ts.tailnet_name ? " · " + page.ts.tailnet_name : "") : ""
                    Pill { text: "Sign Out"; enabledButton: !page.busy
                           onClicked: page.tsCall("server.tailscale.logout", {}, "logout") }
                }
            }
            Text {
                visible: !!page.error
                width: parent.width
                wrapMode: Text.WordWrap
                text: page.error
                color: "#e5534b"
                font.family: Style.uiFont
                font.pixelSize: 12
            }
            Text {
                visible: !!page.host && !!page.host.endpoint && page.ts !== null
                width: parent.width
                wrapMode: Text.WordWrap
                topPadding: 4
                text: "Tailscale changes apply until the server restarts. Start it with --tailscale to keep serving."
                color: Style.t.textSecondary
                font.family: Style.uiFont
                font.pixelSize: 11
            }
        }
    }

    // Clipboard writes go through a hidden TextEdit.
    TextEdit {
        id: clip
        visible: false
        function put(s) { text = s; selectAll(); copy(); }
    }
}
