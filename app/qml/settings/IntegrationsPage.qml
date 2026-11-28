import QtQuick
import LittleArms

// Settings > Integrations: matches Rex for Mac's Coding Agents icon strip,
// setup toggle, per-agent detection badges, and Agent Behavior card.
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

    contentHeight: column.implicitHeight + 40
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    Column {
        id: column
        x: 24
        y: 18
        width: page.width - 48
        spacing: 20

        SettingGroup {
            title: "Coding Agents"
            note: Integrations.error ? Integrations.error : "Teach Claude Code, Codex, OpenCode and Pi how to use Rex."

            // 4-agent icon strip at the top of the card (like Mac).
            Item {
                width: parent ? parent.width : 400
                height: 36
                Row {
                    x: 14
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 10
                    Repeater {
                        model: ["claude", "codex", "opencode", "pi"]
                        delegate: ProgramIcon {
                            required property string modelData
                            program: modelData
                            tiled: false
                            size: 16
                            glyphColor: Style.t.textSecondary
                        }
                    }
                }
            }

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
            title: "Agent Behavior"
            note: "Changes apply to new agent sessions."
            SettingRow {
                title: "Let agents name sessions"
                desc: "Agents label the session after the task they're working on."
                SettingSwitch {
                    checked: Prefs.agentsNameSessions
                    enabled: !Integrations.busy && page.integrated
                    onToggled: on => {
                        Prefs.agentsNameSessions = on;
                        if (page.integrated) Integrations.install(on);
                    }
                }
            }
        }
    }
}
