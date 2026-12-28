pragma Singleton
import QtQuick
import Hyperbox.Ui

// The optional glass look (Settings › Appearance › Glass), off until the app turns it on. All of it
// is in this folder; the rest of the app uses only GlassFill (Surface) and NavGround (navigation).
QtObject {
    // Menus and popovers bend and blur what is behind them.
    property bool menus: false
    // What is behind the window shows through the rail and the sidebar.
    property bool sidebar: false
    // And through the pages: the list, the reader, the settings. The calendar's grid stays solid.
    property bool pages: false
    // How solid the glass is, 0 to 100: at 100 nothing shows through.
    property int opacity: 70
    // A still aurora behind the rail and the sidebar; on glass it is the glass's tint.
    property bool aurora: false
    // How strong the aurora is, 0 to 100.
    property int glow: 50

    // What draws now: the choices above, where the window has shaders.
    readonly property bool menusOn: menus && Graphics.shaders
    // A window can be see-through on Wayland (the app asks for the alpha there).
    readonly property bool windowCan: Graphics.shaders && Qt.platform.pluginName.startsWith("wayland")
    readonly property bool sidebarOn: sidebar && windowCan
    readonly property bool pagesOn: pages && sidebarOn
    // Never clearer than this: the names of the folders must stay readable over any desktop.
    readonly property real solid: sidebarOn ? 0.4 + 0.6 * Math.pow(opacity / 100, 1.6) : 1
    readonly property bool auroraOn: aurora && Graphics.shaders
    // The navigation has more than one flat color, so a fade to that color would show.
    readonly property bool navOn: auroraOn || sidebarOn

    // The child of the window that holds `item`.
    function root(item: Item, top: Item): Item {
        let up = item
        while (up && up.parent !== top) up = up.parent
        return up
    }

    // What glass over `item` shows: the topmost page of its window that does not hold `item`. The
    // window's frame and buttons (z from 1000, Main.qml) are no page.
    function behind(item: Item): Item {
        const top = item?.Window.window?.contentItem ?? null
        const own = top ? root(item, top) : null
        let found = null
        for (const page of top?.children ?? []) {
            if (page === own || !page.visible || page.z >= 1000) continue
            if (page.width < top.width / 2 || page.height < top.height / 2) continue
            if (!found || page.z >= found.z) found = page
        }
        return found
    }

    // Another popup lies under `item`: the page is not what is behind it, so it takes its plain
    // fill. A scrim fills the window and does not count.
    function overPopup(item: Item): bool {
        const top = item?.Window.window?.contentItem ?? null
        const layer = top ? root(item, top) : null
        const own = layer ? root(item, layer) : null
        if (!own) return false
        const at = item.mapToItem(layer, 0, 0)
        for (const other of layer.children) {
            if (other === own) return false
            if (!other.visible || other.z > own.z || other.width >= layer.width && other.height >= layer.height) continue
            if (other.x < at.x + item.width && other.x + other.width > at.x
                && other.y < at.y + item.height && other.y + other.height > at.y) return true
        }
        return false
    }
}
