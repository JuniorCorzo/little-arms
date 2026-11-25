import QtQuick
import QtQuick.Effects
import LittleArms
import "Actions.js" as Actions

// The key sequence hint that appears after Ctrl+Space: what each next key does.
Rectangle {
    id: hint
    property bool shown: false
    readonly property var t: JSON.parse(Theme.tokensJson)

    width: grid.implicitWidth + 32
    height: title.height + grid.implicitHeight + 36
    radius: t.radius
    color: t.lighterBackground
    border.width: 1
    border.color: Qt.alpha(t.foreground, 0.1)
    visible: opacity > 0.01
    opacity: shown ? 1 : 0
    scale: shown ? 1 : 0.97
    Behavior on opacity { NumberAnimation { duration: hint.t.reduceMotion ? 0 : 100 } }
    Behavior on scale { NumberAnimation { duration: hint.t.reduceMotion ? 0 : 120; easing.type: Easing.OutCubic } }

    layer.enabled: true
    layer.effect: MultiEffect {
        shadowEnabled: true
        shadowOpacity: 0.4
        shadowBlur: 0.8
        shadowVerticalOffset: 8
    }

    Row {
        id: title
        x: 16
        y: 14
        spacing: 6
        Repeater {
            model: ["Ctrl", "Space"]
            delegate: Rectangle {
                required property string modelData
                width: capText.implicitWidth + 12
                height: 20
                radius: Math.min(hint.t.radius, 5)
                color: Qt.alpha(hint.t.accent, 0.18)
                border.width: 1
                border.color: Qt.alpha(hint.t.accent, 0.5)
                Text {
                    id: capText
                    anchors.centerIn: parent
                    text: parent.modelData
                    color: hint.t.brightForeground
                    font.family: hint.t.uiFont
                    font.pixelSize: 11
                    renderType: Text.NativeRendering
                }
            }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "then…"
            color: Qt.alpha(hint.t.foreground, 0.55)
            font.family: hint.t.uiFont
            font.pixelSize: 12
            renderType: Text.NativeRendering
        }
    }

    Grid {
        id: grid
        x: 16
        anchors.top: title.bottom
        anchors.topMargin: 12
        columns: 3
        columnSpacing: 22
        rowSpacing: 8
        Repeater {
            model: Actions.leaderHints
            delegate: Row {
                required property var modelData
                spacing: 8
                Rectangle {
                    width: 38
                    height: 20
                    radius: Math.min(hint.t.radius, 5)
                    color: "transparent"
                    border.width: 1
                    border.color: Qt.alpha(hint.t.foreground, 0.18)
                    Text {
                        anchors.centerIn: parent
                        text: parent.parent.modelData.key
                        color: hint.t.brightForeground
                        font.family: hint.t.monoFont
                        font.pixelSize: 11
                        renderType: Text.NativeRendering
                    }
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: parent.modelData.label
                    color: Qt.alpha(hint.t.foreground, 0.75)
                    font.family: hint.t.uiFont
                    font.pixelSize: 13
                    renderType: Text.NativeRendering
                }
            }
        }
    }
}
