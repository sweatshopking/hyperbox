import QtQuick
import Hyperbox.Ui

// The fill of a Surface: its color, or liquid glass in that color for a menu or a popover.
Rectangle {
    id: root

    property QtObject level: null
    property bool shown: visible
    readonly property bool glass: Glass.menusOn && shown && radius > 0
        && level !== null && level === Theme.shadow.popover
    property color fill
    // A card on a glass page: part of the page shows through it, so it stays the more solid one.
    readonly property bool card: Glass.pagesOn && level !== null && level === Theme.shadow.card
    color: pane.item?.clear ? "transparent" : card ? Qt.alpha(fill, 0.6 * fill.a) : fill

    Loader {
        id: pane
        anchors.fill: parent
        active: root.glass
        sourceComponent: LiquidGlass { radius: root.radius; tint: root.fill }
    }
}
