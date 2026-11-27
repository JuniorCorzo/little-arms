import QtQuick
import LittleArms

// Settings > Remote Hosts: the hosts in this computer's Rex server's host
// list, how each one is doing, and adding, editing or removing them.
Item {
    id: page
    property bool showTitle: true
    implicitWidth: 560
    implicitHeight: content.implicitHeight + 48

    readonly property var hosts: Remote.remoteHosts
    property string error: ""

    function tone(h) {
        return h.state === "online" ? "ok" : h.state === "offline" ? "bad" : h.state === "this_computer" || h.state === "duplicate" ? "off" : "warn";
    }
    function addressOf(h) {
        return h.endpoint || (h.endpoints && h.endpoints.length ? h.endpoints.join(", ") : "");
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
        property bool divider: true
        default property alias trailing: trailingRow.children
        width: parent ? parent.width : 0
        // Too narrow for the host's name beside its buttons (at least 120
        // px of it): the buttons go under the name and address.
        // The buttons' width in one line, from the buttons themselves, so
        // it doesn't move as they wrap.
        readonly property real buttonsWidth: {
            let w = 0, n = 0;
            for (const c of trailingRow.children) if (c.visible) { w += c.implicitWidth || c.width; n++; }
            return w + Math.max(0, n - 1) * trailingRow.spacing;
        }
        readonly property bool stacked: width - 14 - 12 - 12 - buttonsWidth < 120
        height: stacked ? texts.implicitHeight + 12 + trailingRow.implicitHeight + 18
                        : Math.max(44, texts.implicitHeight + 18)
        Column {
            id: texts
            x: 14
            width: srow.stacked ? srow.width - 14 - 12 : srow.width - 14 - 12 - 12 - srow.buttonsWidth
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
        }
        // Stacked, the buttons wrap onto more lines when they don't fit one.
        Flow {
            id: trailingRow
            x: srow.stacked ? 14 : srow.width - 12 - width
            y: srow.stacked ? texts.y + texts.implicitHeight + 8 : (srow.height - implicitHeight) / 2
            width: srow.stacked ? srow.width - 14 - 12 : srow.buttonsWidth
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

            Item {
                id: hostsHeader
                width: parent.width
                // Too narrow for the button beside the title (and clear of
                // the close button): it goes under the title.
                readonly property bool stacked: page.showTitle
                    && width < titleText.implicitWidth + 16 + addButton.width + 28
                height: stacked ? titleText.implicitHeight + 8 + addButton.height
                                : Math.max(titleText.implicitHeight, addButton.height)
                Text {
                    id: titleText
                    visible: page.showTitle
                    y: hostsHeader.stacked ? 0 : (parent.height - height) / 2
                    text: "Remote Hosts"
                    color: Style.t.text
                    font.family: Style.uiFont
                    font.pixelSize: 20
                    font.weight: Font.DemiBold
                    renderType: Text.NativeRendering
                }
                Pill {
                    id: addButton
                    // Clear of Settings' close button in the card's corner.
                    x: hostsHeader.stacked ? 0 : parent.width - width - (page.showTitle ? 28 : 0)
                    y: hostsHeader.stacked ? titleText.implicitHeight + 8 : (parent.height - height) / 2
                    text: "Add Host…"
                    icon: "plus"
                    primary: true
                    enabledButton: !!Remote.localHost && Remote.localHost.state === "online"
                    onClicked: Remote.addHost()
                }
            }
            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                text: "Rex servers on other machines, reached over Tailscale, ssh or HTTPS. Their sessions show up in the sidebar under each host. The list lives on this computer’s Rex server, so the rex command sees the same hosts."
                color: Style.t.textSecondary
                font.family: Style.uiFont
                font.pixelSize: 12
                renderType: Text.NativeRendering
            }

            SectionTitle { text: "Remote hosts" }
            Card {
                SettingRow {
                    visible: page.hosts.length === 0
                    divider: false
                    title: "No remote hosts yet"
                    detail: "Add one with its address, such as studio.tail1234.ts.net or ssh://me@box."
                }
                Repeater {
                    model: page.hosts
                    delegate: SettingRow {
                        id: hostRow
                        required property var modelData
                        required property int index
                        divider: index < page.hosts.length - 1
                        title: modelData.label + (modelData.state === "online"
                               ? "  ·  " + modelData.session_count + (modelData.session_count === 1 ? " session" : " sessions") : "")
                        detail: page.addressOf(modelData) + "\n" + Remote.stateLabel(modelData)
                                + (modelData.error && modelData.state !== "online" ? ": " + modelData.error : "")
                                + (modelData.source ? "\nDeclared in " + modelData.source : "")
                        // In the row's Flow, which can't take anchors: the
                        // dot sits in a box as tall as the buttons.
                        Item { width: 8; height: 26
                               Dot { anchors.centerIn: parent; tone: page.tone(hostRow.modelData) } }
                        Pill { visible: ["online", "this_computer", "duplicate"].indexOf(hostRow.modelData.state) < 0
                               text: "Retry"; icon: "refresh-cw"; onClicked: Workspace.retryHost(hostRow.modelData.key) }
                        Pill { text: "Edit"; icon: "pencil"; onClicked: Remote.editHost(hostRow.modelData) }
                        Pill {
                            text: "Remove"
                            icon: "trash-2"
                            onClicked: Remote.removeHost(hostRow.modelData.key, (ok, result) => {
                                page.error = ok ? "" : Remote.errorText(result);
                            })
                        }
                    }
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

            SectionTitle { text: "SSH" }
            Card {
                SettingRow {
                    divider: false
                    title: "Your own ssh"
                    detail: "ssh:// hosts use the system ssh with your keys, agent and ~/.ssh/config, and run rex __internal dial-stdio there. Rex needs to be on that machine’s PATH or in ~/.local/bin. Hosts that need a password or a new host key can’t connect yet; add the key with ssh once first."
                }
            }
        }
    }
}
