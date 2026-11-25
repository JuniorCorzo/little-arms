import QtQuick
import QtQuick.Window
import "Icons.js" as Icons

// A Lucide line icon drawn at the right size for the screen, in any color.
Image {
    id: icon
    property string name
    property color color: "white"
    property real size: 16
    property real stroke: 1.75

    width: size
    height: size
    fillMode: Image.PreserveAspectFit
    smooth: true
    sourceSize.width: Math.ceil(size * Screen.devicePixelRatio)
    sourceSize.height: Math.ceil(size * Screen.devicePixelRatio)
    source: name ? "data:image/svg+xml;utf8," + encodeURIComponent(Icons.svg(name, Qt.rgba(color.r, color.g, color.b, 1).toString(), stroke)) : ""
    opacity: color.a
}
