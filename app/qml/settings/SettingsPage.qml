import QtQuick
import QtQuick.Window
import QtCore
import LittleArms
import "../SettingsSchema.js" as Schema

// A settings page built from SettingsSchema.js, or the search spotlight's
// results across every page when `query` is set.
Flickable {
    id: page
    property string pageId: "general"
    property string query: ""
    signal navigate(string pageId)

    readonly property var info: Schema.page(pageId)
    readonly property var groups: {
        const list = query ? Schema.search(query, Prefs)
                           : Schema.rows.filter(r => r.page === pageId && Schema.visible(r, Prefs));
        const out = [];
        const at = {};
        for (const r of list) {
            const name = query ? Schema.page(r.page).title + " › " + r.section : r.section;
            if (!(name in at)) {
                at[name] = out.length;
                out.push({ title: name, rows: [] });
            }
            out[at[name]].rows.push(r);
        }
        return out;
    }

    readonly property string configPath:
        StandardPaths.writableLocation(StandardPaths.ConfigLocation).toString().replace(/^file:\/\//, "") + "/rex/init.lua"
    readonly property string settingsPath:
        StandardPaths.writableLocation(StandardPaths.ConfigLocation).toString().replace(/^file:\/\//, "") + "/little-arms/settings.ini"
    property string reloadNote: ""

    contentHeight: column.implicitHeight + 48
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    Connections {
        target: Workspace
        function onReply(id, ok, result) {
            if (id !== "settings-config-reload") return;
            const r = JSON.parse(result);
            if (!ok) { page.reloadNote = r.error || "Couldn't reload."; return; }
            const problems = (r.diagnostics || []).length;
            page.reloadNote = problems ? problems + (problems === 1 ? " problem" : " problems") + " in init.lua; run rex config check for details."
                                       : "Reloaded with no problems.";
        }
    }

    Column {
        id: column
        x: 28
        y: 22
        width: page.width - 56
        spacing: 22

        Text {
            text: page.query ? "Results" : (page.info ? page.info.title : "")
            color: Style.t.text
            font.family: Style.uiFont
            font.pixelSize: 20
            font.weight: Font.DemiBold
            renderType: Text.NativeRendering
        }

        Text {
            visible: !!page.query && page.groups.length === 0
            width: parent.width
            wrapMode: Text.Wrap
            text: "No settings match “" + page.query + "”."
            textFormat: Text.PlainText
            color: Style.t.textSecondary
            font.family: Style.uiFont
            font.pixelSize: 13
            renderType: Text.NativeRendering
        }

        Loader {
            width: parent.width
            active: !page.query && page.pageId === "general"
            visible: active
            sourceComponent: SettingGroup {
                title: "App Version"
                Item {
                    width: parent ? parent.width : 400
                    implicitHeight: Math.max(58, aboutTexts.implicitHeight + 22)
                    Image {
                        id: aboutMark
                        x: 14
                        anchors.verticalCenter: parent.verticalCenter
                        width: 36
                        height: 36
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                        mipmap: true
                        sourceSize.width: Math.ceil(width * Screen.devicePixelRatio)
                        sourceSize.height: Math.ceil(height * Screen.devicePixelRatio)
                        source: Qt.resolvedUrl("../../../packaging/icons/little-arms-mark.svg")
                    }
                    Column {
                        id: aboutTexts
                        anchors.left: aboutMark.right
                        anchors.leftMargin: 12
                        anchors.right: parent.right
                        anchors.rightMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2
                        Text {
                            width: parent.width
                            text: "Little Arms " + Qt.application.version
                            color: Style.t.text
                            font.family: Style.uiFont
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                            wrapMode: Text.Wrap
                            renderType: Text.NativeRendering
                        }
                        Text {
                            width: parent.width
                            text: "A Rex client for Linux. Update it with your package manager."
                            color: Style.t.textSecondary
                            font.family: Style.uiFont
                            font.pixelSize: 11
                            lineHeight: 1.1
                            wrapMode: Text.Wrap
                            renderType: Text.NativeRendering
                        }
                    }
                }
            }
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
                        spec: modelData
                        onLinkActivated: p => page.navigate(p)
                    }
                }
            }
        }

        Loader {
            width: parent.width
            active: !page.query && page.pageId === "general"
            visible: active
            sourceComponent: SettingGroup {
                title: "Configuration"
                note: page.reloadNote
                SettingRow {
                    title: "Rex config"
                    desc: page.configPath
                    Row {
                        spacing: 6
                        SettingButton { text: "Open"; onClicked: Qt.openUrlExternally("file://" + page.configPath) }
                        SettingButton {
                            text: "Reload"
                            // The path shown is this machine's init.lua, so reload the local server.
                            onClicked: Workspace.requestHost("settings-config-reload", "local", "server.config_reload", "{}")
                        }
                    }
                }
            }
        }

        Loader {
            width: parent.width
            active: !page.query && page.pageId === "themes"
            visible: active
            sourceComponent: SettingGroup {
                title: "Omarchy"
                note: "Fonts, corners and motion follow Omarchy and Hyprland either way."
                SettingRow {
                    title: "Current theme"
                    desc: Style.t.themeName ? Style.t.themeName.split("-").map(w => w.charAt(0).toUpperCase() + w.slice(1)).join(" ") + (Prefs.themeSource === "rex" ? " (not in use)" : "") : "Not running on Omarchy"
                    SettingButton { text: "Reload Theme"; icon: "refresh-cw"; onClicked: Theme.reload() }
                }
            }
        }

        Loader {
            width: parent.width
            active: !page.query && page.pageId === "developer" && Prefs.developerModeEnabled
            visible: active
            sourceComponent: SettingGroup {
                title: "Diagnostics"
                SettingRow {
                    title: "Settings file"
                    desc: page.settingsPath
                    SettingButton { text: "Open"; onClicked: Qt.openUrlExternally("file://" + page.settingsPath) }
                }
                SettingRow {
                    title: "Stream logging"
                    desc: "Start Little Arms with LITTLE_ARMS_DEBUG=1 to log terminal streams and key mapping to stderr."
                }
            }
        }
    }
}
