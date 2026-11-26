pragma Singleton
import QtQuick
import LittleArms

// Design tokens for every component: the theme (Omarchy or our default)
// plus the corner rule. Rex's look uses soft cards and capsules; "hyprland"
// corners follow Hyprland's decoration:rounding instead.
QtObject {
    readonly property var t: JSON.parse(Theme.tokensJson)

    readonly property bool hyprCorners: Prefs.cornerStyle === "hyprland"
    readonly property real radius: hyprCorners ? t.hyprRadius : t.radius
    readonly property real gap: 8
    readonly property string uiFont: t.uiFont
    readonly property string monoFont: t.monoFont
    // Hyprland's animations off, or Settings > Interface > Animation > Off.
    readonly property bool reduceMotion: t.reduceMotion || Prefs.animationStyle === "off"
    readonly property real motionScale: Prefs.animationStyle === "natural" ? 1.5 : 1

    // A radius for something nested inside a card, capped at `max`.
    function r(max) { return Math.min(radius, max); }
    // Capsules (tabs, rows, buttons): fully round in Rex's look.
    function capsule(height) { return hyprCorners ? Math.min(t.hyprRadius, height / 2) : height / 2; }
    function ms(duration) { return reduceMotion ? 0 : duration * motionScale; }
}
