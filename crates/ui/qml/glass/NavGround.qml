import QtQuick
import Hyperbox.Ui

// The ground of the navigation: its color, with the aurora on it and glass when those are on.
Rectangle {
    id: root

    property color ground: Theme.navGround
    // On glass, the color outside the round corners: that of the page the panel lies on.
    property color around: Glass.pagesOn ? Qt.alpha(Theme.navGround, Glass.solid) : Theme.navGround
    color: ground

    Loader {
        anchors.fill: parent
        active: Glass.navOn
        sourceComponent: Aurora { ground: root.ground; corner: root.radius; around: root.around }
    }
}
