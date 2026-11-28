import QtQuick
import QtQuick.Effects

// A single line of text that fades out at its right edge when it doesn't
// fit, the way Rex's horizontal tabs cut long titles, instead of an ellipsis.
Item {
    id: root
    property alias text: label.text
    property alias color: label.color
    property alias font: label.font
    property real fadeWidth: 28
    // The software renderer can't run the mask; it clips without the fade.
    readonly property bool canFade: GraphicsInfo.api !== GraphicsInfo.Software
    readonly property bool overflowing: label.implicitWidth > width && canFade

    implicitHeight: label.implicitHeight
    clip: true

    Text {
        id: label
        width: Math.max(root.width, implicitWidth)
        anchors.verticalCenter: parent.verticalCenter
        renderType: Text.NativeRendering
        textFormat: Text.PlainText
        visible: !root.overflowing
    }

    // Opaque up to the fade, a ramp to clear at the visible edge, clear after.
    Item {
        id: mask
        width: label.width
        height: label.height
        visible: false
        layer.enabled: root.overflowing
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "#ffffffff" }
                GradientStop { position: Math.max(0, (root.width - root.fadeWidth) / Math.max(1, label.width)); color: "#ffffffff" }
                GradientStop { position: Math.min(1, root.width / Math.max(1, label.width)); color: "#00ffffff" }
                GradientStop { position: 1; color: "#00ffffff" }
            }
        }
    }

    MultiEffect {
        visible: root.overflowing
        x: label.x
        y: label.y
        width: label.width
        height: label.height
        source: label
        maskEnabled: true
        maskSource: mask
        // MultiEffect maps mask alpha through smoothstep(t(1+s)-s, t(1+s), a);
        // t = 0.5, s = 1 makes that smoothstep(0, 1, a), a soft ramp.
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1.0
    }
}
