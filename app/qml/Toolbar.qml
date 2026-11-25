import QtQuick
import LittleArms
import "Actions.js" as Actions

// The horizontal toolbar: session chip, tabs, then activity / palette / new tab.
Item {
    id: bar
    property var view: null
    property var blocks: ({})
    property string sessionLabel: ""
    property string hostLabel: ""
    signal sessionClicked()
    signal paletteClicked()
    signal activityClicked()

    readonly property var t: JSON.parse(Theme.tokensJson)
    implicitHeight: 42

    Row {
        id: left
        anchors.left: parent.left
        anchors.leftMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10

        // Session chip: host glyph, session label, host under it.
        Rectangle {
            id: chip
            height: 32
            width: chipRow.implicitWidth + 16
            radius: Math.min(bar.t.radius, 8)
            color: chipMouse.containsMouse ? Qt.alpha(bar.t.foreground, 0.06) : "transparent"

            Row {
                id: chipRow
                anchors.centerIn: parent
                spacing: 8
                Icon {
                    name: "laptop"
                    size: 15
                    color: Qt.alpha(bar.t.foreground, 0.65)
                    anchors.verticalCenter: parent.verticalCenter
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: -1
                    Text {
                        text: bar.sessionLabel || "Rex"
                        color: bar.t.brightForeground
                        font.family: bar.t.uiFont
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        renderType: Text.NativeRendering
                    }
                    Text {
                        text: bar.hostLabel
                        color: Qt.alpha(bar.t.foreground, 0.55)
                        font.family: bar.t.uiFont
                        font.pixelSize: 11
                        renderType: Text.NativeRendering
                    }
                }
            }
            MouseArea {
                id: chipMouse
                anchors.fill: parent
                hoverEnabled: true
                onClicked: bar.sessionClicked()
            }
        }

        Row {
            spacing: 4
            anchors.verticalCenter: parent.verticalCenter
            Repeater {
                model: bar.view && bar.view.windows ? bar.view.windows : []
                delegate: TabPill {
                    required property var modelData
                    readonly property var info: bar.blocks[modelData.focused_block_id] || ({})
                    title: Actions.windowLabel(modelData) || Actions.displayTitle(info) || "shell"
                    program: info.program || ""
                    active: bar.view && modelData.window_id === bar.view.active_window_id
                    attention: !!info.bell && !active
                    onClicked: Workspace.focusWindow(modelData.window_id)
                }
            }
        }
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        IconButton { icon: "eye"; onClicked: bar.activityClicked() }
        IconButton { icon: "command"; onClicked: bar.paletteClicked() }
        IconButton { icon: "plus"; iconSize: 17; onClicked: Workspace.runAction("client.tab.new", "{}") }
    }
}
