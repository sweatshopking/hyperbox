import QtQuick
import QtQuick.Window
import Hyperbox.Ui

// Run by crates/app/tests/qml.rs. The glass of a popup (qml/glass): it shows the page and not the
// window's frame over it, follows a move, gives way to the plain fill over another popup, and is
// off until it is turned on.
Item {
    id: test
    property bool busy: true
    width: 400
    height: 300

    function check(ok, what) {
        if (!ok) console.error("FAIL: " + what)
    }
    function pane(surface) {
        for (const c of surface.children) for (const l of c.children ?? []) if (l.item?.behind !== undefined) return l.item
        return null
    }

    Window {
        id: window
        width: 400
        height: 300
        visible: true
        Rectangle { id: page; anchors.fill: parent; color: Theme.canvas }
        Item { id: buttons; z: 1000; width: 80; height: 30 }
        Item { id: layer; z: 1000001; anchors.fill: parent
            Item { id: scrim; anchors.fill: parent }
            Surface { id: lower; x: 20; y: 20; width: 100; height: 100; level: Theme.shadow.popover }
            Surface { id: upper; x: 200; y: 20; width: 100; height: 100; level: Theme.shadow.popover }
        }
        Item { id: frame; z: 2000000; anchors.fill: parent }
    }

    property int step: 0
    Timer {
        interval: 200
        repeat: true
        running: true
        onTriggered: {
            const glass = test.pane(upper)
            switch (test.step++) {
            case 0:
                test.check(!glass, "no glass until it is on")
                Glass.menus = true
                if (!Glass.menusOn) { test.busy = false; stop() }
                break
            case 1:
                test.check(glass?.backdrop === page, "the glass shows the page, not the frame")
                test.check(glass?.clear, "a scrim and a popup beside it leave it clear")
                test.check(glass?.behind.x === 200 - glass?.margin, "it shows the part behind it")
                upper.x = 60
                break
            case 2:
                test.check(glass?.behind.x === 60 - glass?.margin, "it follows a move")
                test.check(!glass?.clear, "over another popup it is plain")
                test.check(test.pane(lower)?.clear, "the popup under it stays glass")
                Glass.menus = false
                break
            case 3:
                test.check(!glass, "off again")
                test.busy = false
                stop()
            }
        }
    }
}
