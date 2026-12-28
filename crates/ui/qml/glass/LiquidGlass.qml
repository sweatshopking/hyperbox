// From kogical/fluctus 2cd5654 (libs/liquidglass/LiquidGlass.qml), Apache-2.0: crates/ui/licenses/LIQUIDGLASS-LICENSE.
// Changed for Hyperbox: one recipe, the backdrop found by Glass, the readable-text guard.
import QtQuick
import QtQuick.Effects
import Hyperbox.Ui

// A pane of glass over the page of its window: one shader bends the page at the edge, over a blurred
// copy of it. The copy renews only when the page changes. Text on it keeps its contrast (`ink`).
Item {
    id: root

    property real radius: 12
    property color tint
    property Item backdrop: null

    readonly property bool dark: tint.hslLightness < 0.5
    // A menu lies on text: however clear the glass, that text must be too soft to read.
    readonly property real tintAlpha: 0.62 + 0.0035 * Glass.opacity
    readonly property real frost: 0.75 + 0.0025 * Glass.opacity
    readonly property int margin: 104

    // Over another popup the glass gives way to the plain fill.
    property bool covered: false
    readonly property bool clear: backdrop !== null && !covered

    property rect behind: Qt.rect(0, 0, 1, 1)
    function place() {
        if (!backdrop) return
        const at = mapToItem(backdrop, 0, 0)
        const now = Qt.rect(at.x - margin, at.y - margin, width + 2 * margin, height + 2 * margin)
        if (now === behind) return
        behind = now
        covered = Glass.overPopup(root)
    }
    function find() {
        backdrop = visible ? Glass.behind(root) : null
        behind = Qt.rect(0, 0, 1, 1)
        place()
    }
    onVisibleChanged: find()
    Component.onCompleted: find()
    // mapToItem gives no notice of a move, so look before each frame: a menu slides in, a window
    // resizes. It runs only when the window draws, and asks for no frame.
    Connections {
        target: root.visible ? root.Window.window : null
        function onAfterAnimating() { root.place() }
    }

    ShaderEffectSource {
        id: copy
        visible: false
        sourceItem: root.clear ? root.backdrop : null
        sourceRect: root.behind
        width: root.behind.width
        height: root.behind.height
        smooth: true
    }
    MultiEffect {
        id: blurred
        visible: false
        width: copy.width
        height: copy.height
        source: copy
        autoPaddingEnabled: false
        blurEnabled: true
        blur: root.frost
        blurMax: 48
        blurMultiplier: 1
        layer.enabled: root.clear
    }

    ShaderEffect {
        readonly property real ext: 3

        x: -ext
        y: -ext
        width: root.width + 2 * ext
        height: root.height + 2 * ext
        visible: root.clear && root.width > 0 && root.height > 0

        property size itemSize: Qt.size(width, height)
        property rect glassRect: Qt.rect(ext, ext, root.width, root.height)
        property real radius: root.radius
        property real cut: 0
        property vector4d tint: Qt.vector4d(root.tint.r, root.tint.g, root.tint.b, root.tintAlpha)
        property real bezel: Math.min(20, root.height / 4)
        property real refraction: 46
        property real dispersion: 0.12
        property real magnify: 0.05
        property real edgeBend: 0.25
        property real saturation: 1.35
        property real brightness: 1
        property real hasSource: 1
        property real sourceMargin: root.margin
        // A hairline of light, not a frame: the bend shows the edge, and solid glass has less of both.
        property real rimLight: (root.dark ? 0.32 : 0.6) * (1 - 0.006 * Glass.opacity)
        property real rimWidth: 1.2
        property point lightDir: Qt.point(-0.616, -0.788)
        property real edgeShade: 0.03
        property real sheen: 0.015
        property vector4d innerBorder: Qt.vector4d(1, 1, 1, root.dark ? 0.09 : 0.4)
        property vector4d outerBorder: Qt.vector4d(0, 0, 0, 0)
        property real borderWidth: 1
        property vector4d ink: Qt.vector4d(Theme.fgMuted.r, Theme.fgMuted.g, Theme.fgMuted.b, 4.5)
        property vector4d guard: Qt.vector4d(root.tint.r, root.tint.g, root.tint.b, 1)
        property real grain: 0
        property vector4d shadowColor: Qt.vector4d(0, 0, 0, 0)
        property real shadowBlur: 0
        property point shadowOffset: Qt.point(0, 0)
        property real dpr: Screen.devicePixelRatio
        property point pointerPos: Qt.point(0, 0)
        property real pointerStrength: 0
        property real pointerLight: 0
        property var source: blurred
        fragmentShader: Qt.resolvedUrl("../foundation/shaders/liquidglass.frag.qsb")
    }
}
