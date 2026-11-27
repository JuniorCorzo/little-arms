import QtQuick
import LittleArms
import "../Actions.js" as Actions

// Settings > Shortcuts: every action and the keys that run it, read-only
// for now. Bindings in init.lua win over these once the client reads its
// keymap from the server.
Flickable {
    id: page
    signal navigate(string pageId)
    property string filter: ""

    readonly property var groups: {
        const f = filter.toLowerCase();
        const out = [];
        const at = {};
        const add = (category, title, keys) => {
            if (f && (title + " " + keys).toLowerCase().indexOf(f) < 0) return;
            if (!(category in at)) {
                at[category] = out.length;
                out.push({ title: category, rows: [] });
            }
            out[at[category]].rows.push({ title: title, keys: keys });
        };
        for (const a of Actions.list)
            if (a.category !== "Settings" || a.keys) add(a.category, a.title.replace(/…$/, ""), a.keys);
        for (const h of Actions.leaderHints)
            add("Leader (Ctrl+Space)", h.label, "Ctrl+Space " + h.key.replace(/ \/ /g, "/"));
        return out;
    }

    contentHeight: column.implicitHeight + 48
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    Column {
        id: column
        x: 28
        y: 22
        width: page.width - 56
        spacing: 22

        Item {
            id: shortcutsHeader
            width: parent.width
            // Too narrow for the filter beside the title (and clear of the
            // close button): it goes under the title.
            readonly property bool stacked: width < shortcutsTitle.implicitWidth + 16 + 200 + 34
            height: stacked ? 30 + 8 + 26 : 30
            Text {
                id: shortcutsTitle
                y: (30 - height) / 2
                text: "Shortcuts"
                color: Style.t.text
                font.family: Style.uiFont
                font.pixelSize: 20
                font.weight: Font.DemiBold
                renderType: Text.NativeRendering
            }
            Rectangle {
                x: shortcutsHeader.stacked ? 0 : parent.width - 34 - width
                y: shortcutsHeader.stacked ? 30 + 8 : 2
                // Clear of the close button in the corner, stacked or not.
                width: shortcutsHeader.stacked ? Math.min(200, parent.width - 34) : 200
                height: 26
                radius: Style.r(7)
                color: Style.t.field
                border.width: 1
                border.color: filterInput.activeFocus ? Qt.alpha(Style.t.accent, 0.8) : Style.t.popoverBorder
                Icon { id: glass; name: "search"; size: 13; color: Style.t.textTertiary
                       anchors.left: parent.left; anchors.leftMargin: 8; anchors.verticalCenter: parent.verticalCenter }
                TextInput {
                    id: filterInput
                    anchors.left: glass.right
                    anchors.leftMargin: 6
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    color: Style.t.text
                    font.family: Style.uiFont
                    font.pixelSize: 12
                    clip: true
                    onTextChanged: page.filter = text
                    Text { visible: !filterInput.text; text: "Filter shortcuts"; color: Style.t.textPlaceholder; font: filterInput.font }
                }
            }
        }

        Text {
            width: parent.width
            text: "These are Little Arms' defaults. Bindings in init.lua will take their place once the client reads its keymap from the server."
            color: Style.t.textSecondary
            font.family: Style.uiFont
            font.pixelSize: 12
            wrapMode: Text.Wrap
        }

        Repeater {
            model: page.groups
            delegate: SettingGroup {
                id: group
                required property var modelData
                title: modelData.title
                Repeater {
                    model: group.modelData.rows
                    delegate: SettingRow {
                        required property var modelData
                        title: modelData.title
                        minHeight: 36
                        Row {
                            spacing: 8
                            Text {
                                visible: !modelData.keys
                                text: "None"
                                color: Style.t.textTertiary
                                font.family: Style.uiFont
                                font.pixelSize: 12
                            }
                            Repeater {
                                // A space separates the steps of a sequence.
                                model: modelData.keys ? modelData.keys.split(" ") : []
                                delegate: Row {
                                    required property string modelData
                                    spacing: 3
                                    Repeater {
                                        model: parent.modelData.split(/\+(?!$)/)
                                        delegate: Rectangle {
                                            required property string modelData
                                            width: Math.max(20, cap.implicitWidth + 12)
                                            height: 20
                                            radius: Style.r(5)
                                            color: Style.t.field
                                            border.width: 1
                                            border.color: Style.t.popoverBorder
                                            Text {
                                                id: cap
                                                anchors.centerIn: parent
                                                text: modelData
                                                color: Style.t.textSecondary
                                                font.family: Style.uiFont
                                                font.pixelSize: 11
                                                font.weight: Font.Medium
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
