import QtQuick
import Hyperbox.Ui

// The aurora: the theme's accent and its two neighbors on the color wheel, faint enough for the
// text on it. It follows every theme and draws only when something changes.
ShaderEffect {
    id: root

    // On glass this takes the place of every color under it, down to the window's own, so nothing
    // that lies below the navigation has to know about the glass. What is on it draws as ever.
    blending: !Glass.sidebarOn
    property real solid: Glass.solid
    property real cuts: Glass.sidebarOn ? 1 : 0
    property color around: Theme.navGround

    readonly property bool dark: ground.hslLightness < 0.5
    readonly property color accent: Theme.accentSolid
    function near(turn: real): color {
        // A gray accent has no hue: its aurora is gray light.
        const gray = accent.hslHue < 0 || accent.hslSaturation < 0.08
        return Qt.hsla(gray ? 0 : (accent.hslHue + turn + 1) % 1, gray ? 0 : Math.max(0.35, accent.hslSaturation), dark ? 0.45 : 0.62, 1)
    }

    // Where this item is in the window, looked at before each frame the window draws: mapToItem
    // gives no notice of a move (the panel slides, the rail appears).
    function place() {
        const at = mapToItem(null, 0, 0)
        const now = Qt.vector4d(at.x, at.y, width, height)
        if (now !== area) area = now
    }
    Connections {
        target: root.visible ? root.Window.window : null
        function onAfterAnimating() { root.place() }
    }
    Component.onCompleted: place()

    property vector4d area: Qt.vector4d(0, 0, 1, 1)
    property size field: Qt.size(420, Math.max(1, Window.height))
    property color ground: Theme.navGround
    property real corner: 0
    property color bandA: near(0)
    property color bandB: near(0.10)
    property color bandC: near(-0.13)
    property real strength: !Glass.auroraOn ? 0 : (dark ? 0.34 : 0.30) * (0.3 + 0.014 * Glass.glow)
    // The luminance that the glow may not pass, so the quietest text on it keeps 4.5:1.
    function luminance(c: color): real {
        return 0.2126 * Math.pow(c.r, 2.2) + 0.7152 * Math.pow(c.g, 2.2) + 0.0722 * Math.pow(c.b, 2.2)
    }
    property real limit: dark ? (luminance(Theme.fgSubtle) + 0.05) / 4.5 - 0.05 : (luminance(Theme.fgSubtle) + 0.05) * 4.5 - 0.05
    property real lightGround: dark ? 0 : 1
    fragmentShader: Qt.resolvedUrl("../foundation/shaders/aurora.frag.qsb")
}
