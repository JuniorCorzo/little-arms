import QtQuick
import LittleArms

// Settings > Integrations: teach Claude Code, Codex, OpenCode and Pi how to
// use Rex, through `rex skill setup` and `rex skill remove`.
Flickable {
    id: page
    signal navigate(string pageId)

    readonly property var report: Integrations.statusJson ? JSON.parse(Integrations.statusJson) : null
    readonly property var agents: report ? report.harnesses || [] : []
    readonly property var names: ({ claude: "Claude Code", codex: "Codex", opencode: "OpenCode", pi: "Pi" })

    function installed(agent) {
        return (agent.items || []).some(i => i.kind === "skill" && (i.state === "current" || i.state === "outdated"));
    }
    function outdated(agent) {
        return (agent.items || []).some(i => i.state === "outdated");
    }
    function describe(agent) {
        if (!agent.detected) return "Not found on this computer";
        const parts = [];
        for (const item of agent.items || []) {
            if (item.state === "unsupported") continue;
            const what = item.kind === "hook" ? "Session hook" : "Skill";
            const state = { current: "installed", outdated: "needs an update", missing: "not installed",
                            foreign: "replaced by another skill named rex", unreadable: "unreadable" }[item.state] || item.state;
            parts.push(what + " " + state);
        }
        return parts.join(" · ");
    }
    readonly property bool integrated: agents.some(a => installed(a))
    readonly property bool needsUpdate: agents.some(a => outdated(a))

    Component.onCompleted: Integrations.refresh()

    contentHeight: column.implicitHeight + 48
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    Column {
        id: column
        x: 28
        y: 22
        width: page.width - 56
        spacing: 22

        Text {
            text: "Integrations"
            color: Style.t.text
            font.family: Style.uiFont
            font.pixelSize: 20
            font.weight: Font.DemiBold
            renderType: Text.NativeRendering
        }

        SettingGroup {
            title: "Coding Agents"
            note: Integrations.error ? Integrations.error
                : "The skill teaches an agent the rex command, and the session hook tells it which Rex session and terminal it's in. Some agents ask you to approve a new hook the first time."

            SettingRow {
                title: "Integrate with available agents"
                desc: "Installs a Rex skill and session hooks for supported agents."
                Row {
                    spacing: 8
                    SettingButton {
                        visible: page.integrated && page.needsUpdate
                        text: "Update"
                        primary: true
                        enabled: !Integrations.busy
                        onClicked: Integrations.install(Prefs.agentsNameSessions)
                    }
                    SettingSwitch {
                        anchors.verticalCenter: parent.verticalCenter
                        checked: page.integrated
                        enabled: !Integrations.busy && page.report !== null
                        onToggled: on => on ? Integrations.install(Prefs.agentsNameSessions) : Integrations.uninstall()
                    }
                }
            }

            Repeater {
                model: page.agents
                delegate: SettingRow {
                    required property var modelData
                    title: page.names[modelData.id] || modelData.id
                    desc: page.describe(modelData)
                    opacity: modelData.detected ? 1 : 0.6
                    Rectangle {
                        readonly property bool on: page.installed(modelData)
                        width: badge.implicitWidth + 16
                        height: 20
                        radius: 10
                        color: on ? Qt.alpha(Style.t.palette[2], 0.16) : Qt.alpha(Style.t.text, 0.06)
                        Text {
                            id: badge
                            anchors.centerIn: parent
                            text: parent.on ? (page.outdated(modelData) ? "Outdated" : "Installed")
                                            : modelData.detected ? "Off" : "Not found"
                            color: parent.on ? Style.t.palette[2] : Style.t.textSecondary
                            font.family: Style.uiFont
                            font.pixelSize: 11
                            font.weight: Font.Medium
                        }
                    }
                }
            }
        }

        SettingGroup {
            visible: page.integrated
            title: "Agent Behavior"
            SettingRow {
                title: "Let agents name sessions"
                desc: "Let agents label the session after the task they're working on."
                SettingSwitch {
                    checked: Prefs.agentsNameSessions
                    enabled: !Integrations.busy
                    onToggled: on => {
                        Prefs.agentsNameSessions = on;
                        Integrations.install(on);
                    }
                }
            }
        }
    }
}
