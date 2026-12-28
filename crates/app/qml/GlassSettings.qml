import QtQuick
import QtQuick.Layouts
import Hyperbox.Ui

// Settings › Appearance › Glass: the optional glass look (crates/ui/qml/glass).
SettingGroup {
    id: root

    required property var appearance // glassMenus, glassOpacity, aurora, auroraGlow

    title: qsTr("Glass")
    SettingCard {
        SettingRow {
            visible: Glass.windowCan
            title: qsTr("Glass sidebar")
            description: qsTr("What is behind the window shows through the sidebar.")
            Switch {
                objectName: "glassSidebarSwitch"
                text: qsTr("Glass sidebar")
                hideLabel: true
                checked: root.appearance.glassSidebar
                onToggled: root.appearance.glassSidebar = checked
            }
        }
        SettingRow {
            visible: Glass.sidebarOn
            title: qsTr("Glass pages")
            description: qsTr("The whole window is glass, not only the sidebar.")
            Switch {
                objectName: "glassPagesSwitch"
                text: qsTr("Glass pages")
                hideLabel: true
                checked: root.appearance.glassPages
                onToggled: root.appearance.glassPages = checked
            }
        }
        SettingRow {
            title: qsTr("Glass menus")
            description: qsTr("Menus and pop-ups show and bend what is behind them.")
            Switch {
                objectName: "glassMenusSwitch"
                text: qsTr("Glass menus")
                hideLabel: true
                checked: root.appearance.glassMenus
                onToggled: root.appearance.glassMenus = checked
            }
        }
        SettingRow {
            visible: root.appearance.glassMenus || Glass.windowCan && root.appearance.glassSidebar
            title: qsTr("Opacity")
            description: qsTr("How solid the glass is. Lower shows more of what is behind it.")
            ColorTrack {
                objectName: "glassOpacity"
                Layout.preferredWidth: Theme.px(240)
                Accessible.name: qsTr("Opacity")
                valueText: qsTr("%1%").arg(Math.round(value))
                from: 0
                to: 100
                stepSize: 5
                snapMode: ColorTrack.SnapAlways
                stops: [0, 1, 2, 3, 4, 5, 6].map(i => Qt.alpha(Theme.accentSolid, 0.1 + i * 0.15))
                thumbColor: Theme.accentSolid
                value: root.appearance.glassOpacity
                onMoved: root.appearance.glassOpacity = Math.round(value)
            }
        }
        SettingRow {
            title: qsTr("Aurora")
            description: qsTr("A soft glow behind the sidebar, in the colors of your theme.")
            Switch {
                objectName: "auroraSwitch"
                text: qsTr("Aurora")
                hideLabel: true
                checked: root.appearance.aurora
                onToggled: root.appearance.aurora = checked
            }
        }
        SettingRow {
            visible: root.appearance.aurora
            title: qsTr("Glow")
            description: qsTr("How strong the aurora is.")
            ColorTrack {
                objectName: "auroraGlow"
                Layout.preferredWidth: Theme.px(240)
                Accessible.name: qsTr("Glow")
                valueText: qsTr("%1%").arg(Math.round(value))
                from: 0
                to: 100
                stepSize: 5
                snapMode: ColorTrack.SnapAlways
                stops: [0, 1, 2, 3, 4, 5, 6].map(i => Qt.alpha(Theme.accentSolid, 0.1 + i * 0.15))
                thumbColor: Theme.accentSolid
                value: root.appearance.auroraGlow
                onMoved: root.appearance.auroraGlow = Math.round(value)
            }
        }
    }
}
