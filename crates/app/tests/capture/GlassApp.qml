import QtCore
import QtQuick
import QtQuick.Templates as T
import QtTest
import Hyperbox
import Hyperbox.Ui
import "../../../ui/tests/support"
import "TealAurora.js" as Teal

// Captures of the glass look (Settings › Appearance › Glass) in the demo, in a teal theme. The out
// file's name picks the state, the scheme, the layout, the opacity ("off": no glass, no aurora) and the glow:
//   hb capture crates/app/tests/capture/GlassApp.qml <dir>/menu-dark-classic-balanced-medium.png 1280 800 dark
// States: thread, menu (a message's menu in the list), palette, settings, html (a designed mail), calendar.
Item {
    id: test
    readonly property bool busy: true
    readonly property var args: Qt.application.arguments.filter(a => !a.startsWith("-qmljsdebugger="))
    readonly property string out: args[2]
    readonly property var parts: out.split("/").pop().match(/^(\w+)-(dark|light)-(classic|islands|inverted)-(off|frosted|balanced|clear)-(soft|medium|bright)(?:-([a-z_]+))?\.png$/)
    readonly property string state: parts[1]
    readonly property var main: mainLoader.item
    // A stock theme's id with _ for -, or "gray": a theme with a gray accent.
    readonly property string theme: !parts[6] || parts[6] === "gray" ? "custom:teal-000001" : "stock:" + parts[6].replace("_", "-")
    readonly property string teal: parts[6] === "gray"
        ? JSON.stringify({ format: "hyperbox-theme", version: 1, name: "Gray", dark: { accent: "#a0a0a0" }, light: { accent: "#606060" } })
        : JSON.stringify(Teal.theme)

    Settings { id: look; location: AppInfo.settingsFile; category: "appearance" }
    Component.onCompleted: {
        look.setValue("mode", parts[2])
        look.setValue("theme", "hyperbox")
        look.setValue("layout", parts[3])
        look.setValue("glassMenus", parts[4] !== "off")
        look.setValue("glassSidebar", parts[4] !== "off")
        look.setValue("glassPages", parts[4] !== "off")
        look.setValue("glassOpacity", ({ frosted: 70, clear: 10 })[parts[4]] ?? 35)
        look.setValue("aurora", parts[4] !== "off")
        look.setValue("auroraGlow", ({ soft: 15, bright: 90 })[parts[5]] ?? 50)
        look.sync()
        mainLoader.active = true
    }
    Loader {
        id: mainLoader
        active: false
        sourceComponent: Main { width: 1280; height: 800 }
    }
    Item { id: probe; parent: test.main ? test.main.contentItem : null; readonly property var overlay: T.Overlay.overlay }
    LayoutAudit { id: audit }
    TestEvent { id: input }

    property var shell: null
    function find(item, test) {
        if (!item || !item.visible) return null
        if (test(item)) return item
        for (const child of item.children) {
            const found = find(child, test)
            if (found) return found
        }
        return null
    }
    function row(at) {
        const id = shell.threads.threadId(at)
        return find(shell.listPane.listView, c => c.model?.threadId === id && c.subject !== undefined)
    }
    property real since: 0
    function rested(ms) { return Date.now() - since > ms }
    StepDriver {
        windows: [test.main]
        interval: 100
        timeout: 12000
        steps: [
            { what: "the window", until: () => {
                  test.shell = test.main ? test.find(test.main.contentItem, i => i.compose !== undefined && i.openGlobalMore !== undefined) : null
                  return test.shell !== null && test.shell.thread !== null && test.shell.listPane.listView.count > 4
              }, then: () => {
                  // A size kept from an earlier run may be too narrow for the list.
                  test.main.width = 1280
                  test.main.height = 800
                  Themes.call(1, "save", JSON.stringify({ id: "teal-000001", theme: test.teal }))
              } },
            { what: "the theme", until: () => Themes.listJson.includes("custom:teal-000001") && test.row(3) !== null, then: () => {
                  look.setValue("theme", test.theme)
                  look.sync()
                  const settings = test.main.contentItem.children[0].children.find(c => c.preview !== undefined)
                  settings.themes.appearance.theme = test.theme
                  const r = test.row(test.state === "html" ? 4 : 3)
                  input.mouseClick(r, r.width / 2, r.height / 2, Qt.LeftButton, Qt.NoModifier, -1)
                  test.since = Date.now()
              } },
            { what: "the thread", until: () => test.rested(1000) && (test.state !== "menu" || test.row(3) !== null), then: () => {
                  test.since = Date.now()
                  const r = test.row(3)
                  if (test.state === "menu") input.mouseClick(r, r.width * 0.6, r.height / 2, Qt.RightButton, Qt.NoModifier, -1)
                  else if (test.state === "calendar") test.main.requestWorkspace(true, Qt.OtherFocusReason)
                  else if (test.state === "palette") test.main.openPalette()
                  else if (test.state === "settings") test.main.openSettingsSection(qsTr("Appearance"))
              } },
            { what: "Settings", until: () => test.rested(900), then: () => {
                  test.since = Date.now()
                  if (test.state !== "settings") return
                  const at = test.find(test.main.contentItem, i => i.objectName === "auroraSwitch")
                  let view = at
                  while (view && view.contentY === undefined) view = view.parent
                  if (view) view.contentY = Math.max(0, at.mapToItem(view.contentItem, 0, 0).y - 330)
              } },
            { what: "at rest", until: () => test.rested(test.state === "settings" ? 900 : 2500), then: () => {
                  audit.run(test.main, probe.overlay)
                  test.main.contentItem.grabToImage(image => { image.saveToFile(test.out); Qt.exit(0) })
              } }
        ]
    }
}
