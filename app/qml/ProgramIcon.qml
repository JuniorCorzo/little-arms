import QtQuick
import LittleArms

// The small rounded square that stands for the program in a tab or pane.
Rectangle {
    id: root
    property string program: ""
    property real size: 18
    readonly property var t: JSON.parse(Theme.tokensJson)
    readonly property string kind: {
        const p = program.toLowerCase();
        if (p.indexOf("claude") >= 0) return "claude";
        if (p.indexOf("codex") >= 0) return "codex";
        if (p === "nvim" || p === "vim") return "vim";
        return "shell";
    }

    width: size
    height: size
    radius: Math.min(t.radius, size * 0.28)
    color: kind === "claude" ? "#d97757"
         : kind === "codex" ? "#e8e8e8"
         : kind === "vim" ? "#3f8f3a"
         : Qt.alpha(t.foreground, 0.12)
    border.width: kind === "shell" ? 1 : 0
    border.color: Qt.alpha(t.foreground, 0.12)

    Icon {
        anchors.centerIn: parent
        size: root.size * 0.68
        stroke: 2.2
        name: root.kind === "claude" ? "asterisk" : "terminal"
        color: root.kind === "claude" ? "#ffffff"
             : root.kind === "codex" ? "#111111"
             : root.kind === "vim" ? "#e8ffe6"
             : root.t.foreground
    }
}
