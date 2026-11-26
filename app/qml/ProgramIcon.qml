import QtQuick
import LittleArms

// The small rounded square that stands for the program in a tab or pane.
Rectangle {
    id: root
    property string program: ""
    property string title: ""
    property real size: 16
    readonly property string kind: {
        const p = (program + " " + title).toLowerCase();
        if (p.indexOf("claude") >= 0 || title.indexOf("✳") >= 0) return "claude";
        if (p.indexOf("codex") >= 0) return "codex";
        if (p.indexOf("opencode") >= 0) return "opencode";
        if (p.indexOf("nvim") >= 0 || p.indexOf("vim") === 0) return "vim";
        return "shell";
    }

    width: size
    height: size
    radius: Style.hyprCorners ? Math.min(Style.t.hyprRadius, size * 0.25) : size * 0.25
    color: kind === "claude" ? "#d97757"
         : kind === "codex" ? "#f2f2f2"
         : kind === "opencode" ? "#2b2b2b"
         : kind === "vim" ? "#3f8f3a"
         : Qt.alpha(Style.t.text, 0.1)
    border.width: kind === "shell" || kind === "opencode" ? 1 : 0
    border.color: Qt.alpha(Style.t.text, 0.14)

    Icon {
        anchors.centerIn: parent
        size: root.size * 0.7
        stroke: 2.3
        name: root.kind === "claude" ? "asterisk"
            : root.kind === "codex" ? "command"
            : root.kind === "opencode" ? "square-plus"
            : "terminal"
        color: root.kind === "codex" ? "#111111" : root.kind === "shell" ? Style.t.text : "#ffffff"
    }
}
