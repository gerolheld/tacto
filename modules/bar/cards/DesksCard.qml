import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.core
import qs.ui
import qs.services

// Стол и его окна. Щелчок по окну переходит к нему.
Column {
    id: root
    property var bar
    property var pop
    property var payload: ""
    readonly property var ws: Hyprland.workspaces.values.find(x => (x.id > 0 ? String(x.id) : x.name) === payload) ?? null
    readonly property var wins: ws ? ws.toplevels.values : []
    width: 280; spacing: 4
    CardHead { width: parent.width; title: /^\d+$/.test(root.payload) ? L.t("Стол ") + root.payload : String(root.payload ?? ""); sub: root.wins.length ? L.count(root.wins.length, L.t("окно"), L.t("окна"), L.t("окон")) : L.t("Пусто"); page: "bar" }
    Repeater {
        model: ScriptModel { values: root.wins.slice(0, 7) }
        TactileSurface {
            id: row
            required property var modelData
            readonly property string cls: modelData.lastIpcObject?.class ?? modelData.wayland?.appId ?? ""
            width: root.width; height: 42; radius: Theme.radiusS; color: modelData.activated ? Theme.raised : Theme.clear; hoverColor: Theme.raised
            onClicked: { Hypr.focusWindow(modelData); root.pop.close(); }
            onSecondary: Hypr.closeWindow(modelData)
            AppIcon { x: Theme.s; anchors.verticalCenter: parent.verticalCenter; size: 22; cls: row.cls }
            Txt { x: 40; width: parent.width - 48; anchors.verticalCenter: parent.verticalCenter; text: row.modelData.title || Hypr.nameFor(row.cls); dim: !row.modelData.activated }
        }
    }
}
