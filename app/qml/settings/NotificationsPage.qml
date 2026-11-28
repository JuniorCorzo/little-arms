import QtQuick
import LittleArms

// Settings > Notifications: matches Rex for Mac's In-App Notification 6-slot
// position diagram, Program Activity toggles + Sound volume + Working/Blocked/
// Error/Done per-status controls + Animate blocked tabs, and System Notifications
// including Tailscale alerts.
Flickable {
    id: page
    signal navigate(string pageId)

    property string expandedStatus: ""

    readonly property var defaultStatusPrefs: ({
        working: { tabs: true, notifications: false, sound: false },
        blocked: { tabs: true, notifications: true, sound: true },
        error:   { tabs: true, notifications: true, sound: true },
        done:    { tabs: true, notifications: true, sound: true }
    })

    function statusPref(key) {
        let parsed = {};
        try { parsed = JSON.parse(Prefs.programActivityStatusPrefs || "{}"); } catch (e) {}
        return Object.assign({}, defaultStatusPrefs[key], parsed[key] || {});
    }
    function setStatusField(key, field, value) {
        let parsed = {};
        try { parsed = JSON.parse(Prefs.programActivityStatusPrefs || "{}"); } catch (e) {}
        const cur = Object.assign({}, defaultStatusPrefs[key], parsed[key] || {});
        cur[field] = value;
        parsed[key] = cur;
        Prefs.programActivityStatusPrefs = JSON.stringify(parsed);
    }
    function statusSummary(key) {
        const p = statusPref(key);
        const bits = [];
        if (p.tabs) bits.push("Tabs");
        if (p.notifications) bits.push("Notifications");
        if (p.sound) bits.push("Sound");
        return bits.length ? bits.join(", ") : "Off";
    }
    function positionLabel(pos) {
        return ({
            "top-left": "Displayed top left",
            "top-center": "Displayed top center",
            "top-right": "Displayed top right",
            "bottom-left": "Displayed bottom left",
            "bottom-center": "Displayed bottom center",
            "bottom-right": "Displayed bottom right"
        })[pos] || "Displayed bottom right";
    }

    readonly property var statusRows: [
        { key: "working", title: "Working", icon: "ellipsis", color: "#4a90e2" },
        { key: "blocked", title: "Blocked", icon: "ban", color: "#e5a91a" },
        { key: "error",   title: "Error",   icon: "triangle-alert", color: "#e5534b" },
        { key: "done",    title: "Done",    icon: "circle-check", color: "#4fb84f" }
    ]

    contentHeight: column.implicitHeight + 40
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    Column {
        id: column
        x: 24
        y: 18
        width: page.width - 48
        spacing: 20

        // In-App Notifications: 6-slot clickable window diagram (like Mac).
        SettingGroup {
            title: "In-App Notifications"
            SettingRow {
                title: "Notification position"
                desc: page.positionLabel(Prefs.notificationPosition)
                minHeight: 68
                Rectangle {
                    width: 108
                    height: 54
                    radius: Style.r(8)
                    color: Style.t.chrome
                    border.width: 1
                    border.color: Style.t.popoverBorder
                    Grid {
                        anchors.fill: parent
                        anchors.margins: 6
                        columns: 3
                        rows: 2
                        columnSpacing: 5
                        rowSpacing: 14
                        Repeater {
                            model: ["top-left", "top-center", "top-right", "bottom-left", "bottom-center", "bottom-right"]
                            delegate: Rectangle {
                                required property string modelData
                                readonly property bool chosen: Prefs.notificationPosition === modelData
                                width: 28; height: 14; radius: 4
                                color: chosen ? Style.t.accent : Qt.alpha(Style.t.text, 0.12)
                                Icon {
                                    visible: parent.chosen
                                    anchors.centerIn: parent
                                    name: "check"
                                    size: 10
                                    stroke: 2.5
                                    color: Style.t.onAccent
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Prefs.notificationPosition = modelData
                                }
                            }
                        }
                    }
                }
            }
        }

        // Program Activity
        SettingGroup {
            title: "Program Activity"
            note: !Notifier.available ? "Desktop notifications need notify-send from libnotify." : ""

            SettingRow {
                title: "Show activity in tabs"
                desc: "Show working dots, progress pies, and needs-attention dots on tabs."
                SettingSwitch {
                    checked: Prefs.showsProgramStatusInTabs
                    onToggled: on => Prefs.showsProgramStatusInTabs = on
                }
            }
            SettingRow {
                title: "Show system notifications"
                desc: "Send a desktop notification when a program reports a status while Little Arms is in the background."
                SettingSwitch {
                    checked: Prefs.showsProgramActivityNotifications
                    enabled: Notifier.available
                    onToggled: on => Prefs.showsProgramActivityNotifications = on
                }
            }
            SettingRow {
                title: "Play sounds"
                desc: "Play a sound when a program in a tab is blocked, errors, or finishes."
                SettingSwitch {
                    checked: Prefs.playsProgramActivitySounds
                    onToggled: on => {
                        Prefs.playsProgramActivitySounds = on;
                        if (on) Notifier.playSound("done", Prefs.programActivitySoundVolume);
                    }
                }
            }
            SettingRow {
                title: "Sound volume"
                Row {
                    spacing: 8
                    Icon { anchors.verticalCenter: parent.verticalCenter; name: "volume-1"; size: 14; color: Style.t.textSecondary }
                    SettingSlider {
                        anchors.verticalCenter: parent.verticalCenter
                        from: 0.0; to: 1.0; stepSize: 0.05; unit: "%"
                        value: Prefs.programActivitySoundVolume
                        onMoved: v => Prefs.programActivitySoundVolume = v
                    }
                    Icon { anchors.verticalCenter: parent.verticalCenter; name: "volume-2"; size: 14; color: Style.t.textSecondary }
                    SettingButton {
                        text: "Test"
                        onClicked: Notifier.playSound("done", Prefs.programActivitySoundVolume)
                    }
                }
            }
        }

        // Per-status channels: Working, Blocked, Error, Done (matching Mac's colored badges).
        SettingGroup {
            Repeater {
                model: page.statusRows
                delegate: Column {
                    id: stWrap
                    required property var modelData
                    readonly property bool expanded: page.expandedStatus === modelData.key
                    readonly property var pref: Prefs.programActivityStatusPrefs !== undefined ? page.statusPref(modelData.key) : ({})
                    width: parent ? parent.width : 400

                    Item {
                        width: parent.width
                        height: 50
                        Rectangle {
                            visible: stWrap.Positioner.isFirstItem === false
                            x: 14; width: parent.width - 14; height: 1
                            color: Style.t.divider; opacity: 0.45
                        }
                        Rectangle {
                            id: badge
                            x: 14; anchors.verticalCenter: parent.verticalCenter
                            width: 24; height: 24; radius: 12
                            color: stWrap.modelData.color
                            Icon { anchors.centerIn: parent; name: stWrap.modelData.icon; size: 13; stroke: 2.2; color: "#ffffff" }
                        }
                        Column {
                            anchors.left: badge.right; anchors.leftMargin: 12
                            anchors.right: chev.left; anchors.rightMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 1
                            Text { text: stWrap.modelData.title; color: Style.t.text; font.family: Style.uiFont; font.pixelSize: 13 }
                            Text { text: page.statusSummary(stWrap.modelData.key); color: Style.t.textSecondary; font.family: Style.uiFont; font.pixelSize: 11 }
                        }
                        Icon {
                            id: chev
                            anchors.right: parent.right; anchors.rightMargin: 14
                            anchors.verticalCenter: parent.verticalCenter
                            name: stWrap.expanded ? "chevron-down" : "chevron-right"
                            size: 14; color: Style.t.textTertiary
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: page.expandedStatus = stWrap.expanded ? "" : stWrap.modelData.key
                        }
                    }

                    // Expanded per-channel toggles.
                    Rectangle {
                        visible: stWrap.expanded
                        width: parent.width
                        height: visible ? expRow.implicitHeight + 16 : 0
                        color: Qt.alpha(Style.t.chrome, 0.55)
                        Row {
                            id: expRow
                            x: 50; y: 8
                            spacing: 18
                            Row {
                                spacing: 8
                                Text { anchors.verticalCenter: parent.verticalCenter; text: "Tabs"; color: Style.t.textSecondary; font.family: Style.uiFont; font.pixelSize: 12 }
                                SettingSwitch { checked: !!stWrap.pref.tabs; onToggled: on => page.setStatusField(stWrap.modelData.key, "tabs", on) }
                            }
                            Row {
                                spacing: 8
                                Text { anchors.verticalCenter: parent.verticalCenter; text: "Notifications"; color: Style.t.textSecondary; font.family: Style.uiFont; font.pixelSize: 12 }
                                SettingSwitch { checked: !!stWrap.pref.notifications; onToggled: on => page.setStatusField(stWrap.modelData.key, "notifications", on) }
                            }
                            Row {
                                spacing: 8
                                Text { anchors.verticalCenter: parent.verticalCenter; text: "Sound"; color: Style.t.textSecondary; font.family: Style.uiFont; font.pixelSize: 12 }
                                SettingSwitch { checked: !!stWrap.pref.sound; onToggled: on => page.setStatusField(stWrap.modelData.key, "sound", on) }
                            }
                        }
                    }
                }
            }
        }

        SettingGroup {
            SettingRow {
                title: "Include idle processes in activity"
                desc: "Keep tabs whose programs report that they're idle in the Activity list, even after you've seen them."
                SettingSwitch {
                    checked: Prefs.showsIdleProgramsInActivity
                    onToggled: on => Prefs.showsIdleProgramsInActivity = on
                }
            }
            SettingRow {
                title: "Animate blocked tabs"
                desc: "Bounce the icon and highlight the message. The badge always shows."
                SettingSwitch {
                    checked: Prefs.animateBlockedTabs
                    onToggled: on => Prefs.animateBlockedTabs = on
                }
            }
            SettingRow {
                title: "Group activity"
                desc: "List program activity by priority or by session."
                SettingSegmented {
                    choices: [{ id: "priority", title: "By Priority" }, { id: "session", title: "By Session" }]
                    value: Prefs.activityGrouping
                    onPicked: id => Prefs.activityGrouping = id
                }
            }
        }

        // System Notifications
        SettingGroup {
            title: "System Notifications"
            SettingRow {
                title: "Terminal notifications"
                desc: "Programs can send notifications with OSC 9 or OSC 777."
                SettingSwitch {
                    checked: Prefs.allowsTerminalNotifications
                    enabled: Notifier.available
                    onToggled: on => Prefs.allowsTerminalNotifications = on
                }
            }
            SettingRow {
                title: "Tailscale sign-in"
                desc: "Notify when Rex needs you to sign in to Tailscale."
                SettingSwitch {
                    checked: Prefs.notifyTailscaleSignIn
                    enabled: Notifier.available
                    onToggled: on => Prefs.notifyTailscaleSignIn = on
                }
            }
            SettingRow {
                title: "Tailscale device approval"
                desc: "Notify when a tailnet administrator must approve this computer."
                SettingSwitch {
                    checked: Prefs.notifyTailscaleApproval
                    enabled: Notifier.available
                    onToggled: on => Prefs.notifyTailscaleApproval = on
                }
            }
            SettingRow {
                title: "Tailscale failures"
                desc: "Notify when Tailscale stops or reports an error."
                SettingSwitch {
                    checked: Prefs.notifyTailscaleFailures
                    enabled: Notifier.available
                    onToggled: on => Prefs.notifyTailscaleFailures = on
                }
            }
        }
    }
}
