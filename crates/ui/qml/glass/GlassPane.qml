import QtQuick
import Hyperbox.Ui

// The first child of a page's ground: with glass on the pages, it takes the place of the ground and
// of all that lies under it, so what is behind the window shows through. What is on the ground
// (text, icons) draws as ever.
//     Rectangle { color: Theme.canvas; GlassPane {} ... }
Loader {
    id: root

    property color ground: parent?.color ?? "transparent"
    property real corner: parent?.radius ?? 0
    anchors.fill: parent
    active: Glass.pagesOn
    sourceComponent: ShaderEffect {
        blending: false
        property color tint: Qt.alpha(root.ground, Glass.solid)
        property color around: Qt.alpha(Theme.navGround, Glass.solid)
        property real corner: root.corner
        property size size: Qt.size(width, height)
        fragmentShader: Qt.resolvedUrl("../foundation/shaders/glasspane.frag.qsb")
    }
}
