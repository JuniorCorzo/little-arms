import QtQuick
import LittleArms

// A quiet capsule at the bottom of the panes, for links: one when a click
// starts a forward from a remote host (with Copy Link, as in Rex), or when a
// link can't be opened. It goes away by itself unless the pointer is on it.
Rectangle {
    id: notice
    property string message: ""
    property string link: ""
    property bool failed: false
    property bool shown: false

    function forwarded(hostLabel, original, url) {
        const target = original.replace(/^[a-z]+:\/\//i, "").replace(/\/.*$/, "");
        show(false, "Forwarding " + target + " from " + hostLabel, url);
    }
    function failure(text) { show(true, text, ""); }
    function show(isError, text, url) {
        failed = isError;
        message = text;
        link = url;
        copiedTimer.stop();
        shown = true;
        hideTimer.restart();
    }

    // The widest it may be; Main sizes it to the pane area it centers on.
    property real maxWidth: 400
    // Too narrow for the Copy Link label: an icon does instead.
    readonly property bool compact: maxWidth < 240
    width: Math.max(0, Math.min(row.implicitWidth + 28, maxWidth))
    clip: true
    height: 34
    radius: Style.capsule(34)
    color: Style.t.container
    border.width: 1
    border.color: Style.t.popoverBorder
    opacity: shown ? 1 : 0
    // A pane too narrow for even the buttons skips the notice; the link
    // still opened.
    visible: opacity > 0.01 && maxWidth >= 110
    Behavior on opacity { NumberAnimation { duration: Style.ms(160) } }

    Timer {
        id: hideTimer
        interval: notice.failed ? 6000 : 8000
        running: false
        onTriggered: if (!hover.hovered) notice.shown = false; else restart()
    }
    Timer { id: copiedTimer; interval: 1400 }
    HoverHandler { id: hover }

    // Qt Quick has no clipboard API; a hidden editor copies for us.
    TextEdit { id: clip; visible: false; textFormat: TextEdit.PlainText }

    Row {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        x: 14
        spacing: 8
        Icon {
            anchors.verticalCenter: parent.verticalCenter
            name: notice.failed ? "circle-alert" : "link"
            size: 14
            color: notice.failed ? Style.t.palette[1] : Style.t.textSecondary
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            // Whatever the icon, buttons and gaps leave of the widest it may be.
            width: Math.max(0, Math.min(implicitWidth,
                   notice.maxWidth - 28 - 22 - (copy.visible ? copy.width + 8 : 0) - close.width - 8))
            text: notice.message
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: Style.t.text
            font.family: Style.uiFont
            font.pixelSize: 12
            renderType: Text.NativeRendering
        }
        Rectangle {
            id: copy
            visible: notice.link !== ""
            anchors.verticalCenter: parent.verticalCenter
            width: notice.compact ? 22 : copyLabel.implicitWidth + 16
            height: 22
            radius: Style.capsule(22)
            color: copyMouse.pressed ? Qt.alpha(Style.t.text, 0.16)
                 : copyMouse.containsMouse ? Qt.alpha(Style.t.text, 0.1) : Qt.alpha(Style.t.text, 0.06)
            Icon {
                visible: notice.compact
                anchors.centerIn: parent
                name: copiedTimer.running ? "check" : "copy"
                size: 12
                color: Style.t.text
            }
            Text {
                id: copyLabel
                visible: !notice.compact
                anchors.centerIn: parent
                text: copiedTimer.running ? "Copied" : "Copy Link"
                textFormat: Text.PlainText
                color: Style.t.text
                font.family: Style.uiFont
                font.pixelSize: 11
                font.weight: Font.Medium
                renderType: Text.NativeRendering
            }
            MouseArea {
                id: copyMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    clip.text = notice.link;
                    clip.selectAll();
                    clip.copy();
                    clip.text = "";
                    copiedTimer.restart();
                    hideTimer.restart();
                }
            }
        }
        IconButton {
            id: close
            anchors.verticalCenter: parent.verticalCenter
            implicitWidth: 20
            implicitHeight: 20
            icon: "x"
            iconSize: 12
            onClicked: notice.shown = false
        }
    }
}
