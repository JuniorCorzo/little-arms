import QtQuick
import QtQuick.Shapes
import LittleArms

// A tab's program status: a pulsing dot while working (a pie when the program
// reports progress), an accent dot when it needs you, red when it failed, a
// check when it's done.
Item {
    id: dot
    property string status: ""
    property var progress: null
    property real size: 8
    width: size
    height: size
    visible: status !== "" && status !== "idle"

    readonly property color tint: status === "blocked" ? Style.t.accent
                                : status === "error" ? Style.t.palette[1]
                                : status === "done" ? Style.t.palette[2]
                                : Style.t.textSecondary

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        visible: dot.status !== "done" && !(dot.status === "working" && dot.progress !== null)
        color: dot.tint
        opacity: dot.status === "working" ? dot.pulse
               : ((dot.status === "blocked" || dot.status === "error") && Prefs.animateBlockedTabs ? dot.attentionPulse : 1)
        scale: (dot.status === "blocked" || dot.status === "error") && Prefs.animateBlockedTabs ? dot.attentionScale : 1
    }
    property real pulse: 1
    SequentialAnimation on pulse {
        running: dot.visible && dot.status === "working" && !Style.reduceMotion
        loops: Animation.Infinite
        NumberAnimation { from: 1; to: 0.35; duration: 700; easing.type: Easing.InOutSine }
        NumberAnimation { from: 0.35; to: 1; duration: 700; easing.type: Easing.InOutSine }
    }
    property real attentionPulse: 1
    property real attentionScale: 1
    ParallelAnimation {
        running: dot.visible && (dot.status === "blocked" || dot.status === "error") && Prefs.animateBlockedTabs && !Style.reduceMotion
        loops: Animation.Infinite
        SequentialAnimation {
            NumberAnimation { target: dot; property: "attentionPulse"; from: 1; to: 0.45; duration: 550; easing.type: Easing.InOutSine }
            NumberAnimation { target: dot; property: "attentionPulse"; from: 0.45; to: 1; duration: 550; easing.type: Easing.InOutSine }
            PauseAnimation { duration: 400 }
        }
        SequentialAnimation {
            NumberAnimation { target: dot; property: "attentionScale"; from: 1; to: 1.28; duration: 550; easing.type: Easing.InOutSine }
            NumberAnimation { target: dot; property: "attentionScale"; from: 1.28; to: 1; duration: 550; easing.type: Easing.InOutSine }
            PauseAnimation { duration: 400 }
        }
    }

    // Progress pie.
    Shape {
        anchors.fill: parent
        visible: dot.status === "working" && dot.progress !== null
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: Qt.alpha(dot.tint, 0.5)
            strokeWidth: 1
            fillColor: "transparent"
            PathAngleArc { centerX: dot.size / 2; centerY: dot.size / 2; radiusX: dot.size / 2 - 0.5; radiusY: dot.size / 2 - 0.5; startAngle: 0; sweepAngle: 360 }
        }
        ShapePath {
            strokeColor: "transparent"
            fillColor: dot.tint
            startX: dot.size / 2; startY: dot.size / 2
            PathAngleArc { centerX: dot.size / 2; centerY: dot.size / 2; radiusX: dot.size / 2; radiusY: dot.size / 2
                startAngle: -90; sweepAngle: 3.6 * Math.max(0, Math.min(100, dot.progress || 0)) }
        }
    }

    Icon {
        anchors.centerIn: parent
        visible: dot.status === "done"
        name: "check"
        size: dot.size + 4
        stroke: 3
        color: dot.tint
    }
}
