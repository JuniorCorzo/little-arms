import QtQuick
import QtQuick.Effects
import LittleArms
import "Actions.js" as Actions

// The key-sequence hint after the leader: what each next key does.
Rectangle {
    id: hint
    property bool shown: false
    // The leader's chord ("Ctrl+Space") and the overrides of its keys.
    property string chord: ""
    property var overrides: ({})
    // The widest it may be (the window, less margins): fewer columns when
    // three don't fit.
    property real maxWidth: 100000
    readonly property real cellWidth: {
        let m = 0;
        for (let i = 0; i < grid.children.length; i++) m = Math.max(m, grid.children[i].implicitWidth || 0);
        return m;
    }
    clip: true

    width: Math.min(grid.implicitWidth + 32, maxWidth)
    height: title.height + grid.implicitHeight + 36
    radius: Style.r(12)
    color: Style.t.container
    border.width: 1
    border.color: Style.t.popoverBorder
    visible: opacity > 0.01
    opacity: shown ? 1 : 0
    scale: shown ? 1 : 0.98
    Behavior on opacity { NumberAnimation { duration: Style.ms(100) } }
    Behavior on scale { NumberAnimation { duration: Style.ms(120); easing.type: Easing.OutCubic } }
    // No layer effects under the software renderer, which can't draw them
        // (the card would vanish); it goes without its shadow instead.
        layer.enabled: GraphicsInfo.api !== GraphicsInfo.Software
    layer.effect: MultiEffect { shadowEnabled: true; shadowOpacity: 0.5; shadowBlur: 0.8; shadowVerticalOffset: 8 }

    component Keycap: Rectangle {
        property alias label: capText.text
        property bool lit: false
        width: Math.max(22, capText.implicitWidth + 12)
        height: 20
        radius: Style.r(5)
        color: lit ? Style.t.accent : Style.t.field
        Text {
            id: capText
            anchors.centerIn: parent
            color: parent.lit ? Style.t.onAccent : Style.t.text
            font.family: Style.uiFont
            font.pixelSize: 11
            renderType: Text.NativeRendering
        }
    }

    Row {
        id: title
        x: 16
        y: 14
        spacing: 5
        Repeater {
            model: hint.chord.split("+")
            delegate: Keycap { required property string modelData; label: modelData; lit: true }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            leftPadding: 4
            text: "Waiting for the next key…"
            color: Style.t.textSecondary
            font.family: Style.uiFont
            font.pixelSize: 12
            renderType: Text.NativeRendering
        }
    }

    Grid {
        id: grid
        x: 16
        anchors.top: title.bottom
        anchors.topMargin: 12
        columns: Math.max(1, Math.min(3, Math.floor((hint.maxWidth - 32 + columnSpacing) / Math.max(1, hint.cellWidth + columnSpacing))))
        columnSpacing: 22
        rowSpacing: 8
        Repeater {
            model: Actions.leaderKeys(hint.overrides).filter(k => k.hint && k.key)
            delegate: Row {
                required property var modelData
                spacing: 8
                Keycap { width: 38; label: parent.modelData.key }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: parent.modelData.label
                    color: Style.t.text
                    font.family: Style.uiFont
                    font.pixelSize: 13
                    renderType: Text.NativeRendering
                }
            }
        }
    }
}
