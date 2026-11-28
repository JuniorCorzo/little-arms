import QtQuick
import QtQuick.Window
import LittleArms
import "Programs.js" as Programs

// The program glyph for a tab or pane, drawn with Rex's own glyphs. In tabs
// it sits on a small rounded tile, and a tab running several programs stacks
// the other tiles behind it: peeking out above in the sidebar, fanned out to
// the right in horizontal tabs. Pane headers use the bare glyph.
Item {
    id: root
    // Glyph names, front first. Leave empty to derive one from program/title.
    property var glyphs: []
    property string program: ""
    property string title: ""
    property bool tiled: true
    property real size: 18
    property int maxStack: 3
    property color glyphColor: Style.t.text
    // Where tiles behind the front one peek out: "up" or "right".
    property string fan: "up"
    readonly property real peek: size * 0.3

    readonly property var list: (glyphs && glyphs.length ? glyphs : [Programs.glyphFor(program, title)]).slice(0, tiled ? maxStack : 1)

    // Fanned tiles take room beside the front one, so the title moves over.
    implicitWidth: fan === "right" && tiled ? size + peek * (list.length - 1) : size
    implicitHeight: size
    width: implicitWidth
    height: size

    component Glyph: Image {
        id: glyph
        property string name
        property color tint
        fillMode: Image.PreserveAspectFit
        smooth: true
        mipmap: true
        sourceSize.width: Math.ceil(width * Screen.devicePixelRatio)
        sourceSize.height: Math.ceil(height * Screen.devicePixelRatio)
        source: Programs.isMono(name)
                ? Programs.monoUrl(name, Qt.rgba(tint.r, tint.g, tint.b, 1).toString())
                : Qt.resolvedUrl("../resources/glyphs/" + name + ".svg")
    }

    // Untiled: just the glyph, in the text color.
    Glyph {
        visible: !root.tiled
        anchors.fill: parent
        name: root.list[0]
        tint: root.glyphColor
    }

    Repeater {
        model: root.tiled ? root.list.length : 0
        delegate: Rectangle {
            id: tile
            required property int index
            readonly property string name: root.list[index]
            readonly property var brand: Programs.brands[name] || null
            // Neutral tiles come from the theme so Omarchy colors carry through.
            readonly property color base: Qt.tint(Style.t.card, Qt.alpha(Style.t.text, 0.16))

            z: -index
            width: root.size
            height: root.size
            x: root.fan === "right" ? root.peek * index : 0
            y: root.fan === "right" ? 0 : -root.size * 0.2 * index
            scale: 1 - 0.14 * index
            transformOrigin: root.fan === "right" ? Item.Right : Item.Top
            radius: Style.hyprCorners ? Math.min(Style.t.hyprRadius, root.size * 0.28) : root.size * 0.28
            gradient: Gradient {
                GradientStop { position: 0; color: tile.brand ? Qt.lighter(tile.brand.tile, 1.06) : Qt.lighter(tile.base, 1.12) }
                GradientStop { position: 1; color: tile.brand ? Qt.darker(tile.brand.tile, 1.06) : Qt.darker(tile.base, 1.08) }
            }
            border.width: 1
            border.color: Qt.rgba(0, 0, 0, 0.45)

            // A faint top highlight, like the Mac's beveled tiles.
            Rectangle {
                anchors.fill: parent
                anchors.margins: 1
                radius: parent.radius - 1
                color: "transparent"
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, tile.brand ? 0.12 : 0.06)
            }

            Glyph {
                anchors.centerIn: parent
                width: root.size * 0.62
                height: width
                name: tile.name
                tint: tile.brand ? tile.brand.glyph : tile.name === "terminal" ? Style.t.palette[2] : Style.t.text
                visible: tile.index === 0
            }

            // Tiles further back sit in shadow.
            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                visible: tile.index > 0
                color: Qt.rgba(0, 0, 0, 0.28)
            }
        }
    }
}
